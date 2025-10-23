# Технологии для Day 5

## Основные технологии

### Go 1.25+
- **Последняя стабильная версия** - используем новейшие возможности
- **Улучшенная производительность** - оптимизации компилятора
- **Новые стандартные библиотеки** - расширенная функциональность

### Docker
- **Контейнеризация** - изоляция сервисов
- **Docker Compose** - оркестрация сервисов
- **Multi-stage builds** - оптимизированные образы
- **Health checks** - проверка состояния

### Docker Go API
- **Управление контейнерами** - программное управление
- **Мониторинг** - отслеживание состояния
- **Логи** - получение логов контейнеров
- **Метрики** - сбор метрик ресурсов

### HTTP клиент
- **net/http** - стандартный HTTP клиент
- **Context поддержка** - для таймаутов и отмены
- **Простота использования** - минимальная настройка
- **Производительность** - оптимизированная работа

### Мониторинг ресурсов
- **CPU мониторинг** - отслеживание использования процессора
- **Memory мониторинг** - отслеживание использования памяти
- **GPU мониторинг** - отслеживание использования видеокарты
- **Disk мониторинг** - отслеживание использования диска

## Архитектурные решения

### Локальные модели
```go
type LocalModel struct {
    Name        string            `json:"name"`
    Image       string            `json:"image"`
    Port        int               `json:"port"`
    Status      string            `json:"status"`
    ContainerID string            `json:"container_id"`
    Resources   ResourceUsage     `json:"resources"`
    Config      ModelConfig       `json:"config"`
}

type ModelConfig struct {
    MaxTokens     int     `json:"max_tokens"`
    Temperature   float64 `json:"temperature"`
    TopP          float64 `json:"top_p"`
    Timeout       int     `json:"timeout"`
    MemoryLimit   string  `json:"memory_limit"`
    CPULimit      string  `json:"cpu_limit"`
}
```

### Управление контейнерами
```go
type DockerManager struct {
    client *docker.Client
    models map[string]*LocalModel
    logger *slog.Logger
}

func (dm *DockerManager) StartModel(modelName string) error {
    model, exists := dm.models[modelName]
    if !exists {
        return fmt.Errorf("model %s not found", modelName)
    }
    
    // Создание контейнера
    containerConfig := &container.Config{
        Image: model.Image,
        ExposedPorts: map[nat.Port]struct{}{
            nat.Port(fmt.Sprintf("%d/tcp", model.Port)): {},
        },
        Env: []string{
            fmt.Sprintf("MODEL_NAME=%s", model.Name),
            fmt.Sprintf("MAX_TOKENS=%d", model.Config.MaxTokens),
            fmt.Sprintf("TEMPERATURE=%f", model.Config.Temperature),
        },
    }
    
    hostConfig := &container.HostConfig{
        PortBindings: map[nat.Port][]nat.PortBinding{
            nat.Port(fmt.Sprintf("%d/tcp", model.Port)): {{
                HostIP:   "0.0.0.0",
                HostPort: fmt.Sprintf("%d", model.Port),
            }},
        },
        Resources: container.Resources{
            Memory:     model.Config.MemoryLimit,
            NanoCPUs:   dm.parseCPULimit(model.Config.CPULimit),
        },
    }
    
    // Запуск контейнера
    resp, err := dm.client.ContainerCreate(
        context.Background(),
        containerConfig,
        hostConfig,
        nil,
        nil,
        modelName,
    )
    if err != nil {
        return fmt.Errorf("failed to create container: %w", err)
    }
    
    model.ContainerID = resp.ID
    model.Status = "starting"
    
    // Запуск контейнера
    if err := dm.client.ContainerStart(
        context.Background(),
        resp.ID,
        types.ContainerStartOptions{},
    ); err != nil {
        return fmt.Errorf("failed to start container: %w", err)
    }
    
    model.Status = "running"
    dm.logger.Info("model started", "model", modelName, "container", resp.ID)
    
    return nil
}
```

### Мониторинг ресурсов
```go
type ResourceMonitor struct {
    dockerClient *docker.Client
    logger       *slog.Logger
}

type ResourceUsage struct {
    CPUUsage    float64 `json:"cpu_usage"`
    MemoryUsage int64   `json:"memory_usage"`
    MemoryLimit int64   `json:"memory_limit"`
    GPUUsage    float64 `json:"gpu_usage,omitempty"`
    DiskUsage   int64   `json:"disk_usage"`
    NetworkRx   int64   `json:"network_rx"`
    NetworkTx   int64   `json:"network_tx"`
}

func (rm *ResourceMonitor) GetContainerStats(containerID string) (*ResourceUsage, error) {
    stats, err := rm.dockerClient.ContainerStats(
        context.Background(),
        containerID,
        false,
    )
    if err != nil {
        return nil, err
    }
    defer stats.Body.Close()
    
    var v types.Stats
    if err := json.NewDecoder(stats.Body).Decode(&v); err != nil {
        return nil, err
    }
    
    // Расчет использования CPU
    cpuDelta := float64(v.CPUStats.CPUUsage.TotalUsage - v.PreCPUStats.CPUUsage.TotalUsage)
    systemDelta := float64(v.CPUStats.SystemUsage - v.PreCPUStats.SystemUsage)
    cpuUsage := 0.0
    if systemDelta > 0 {
        cpuUsage = (cpuDelta / systemDelta) * float64(len(v.CPUStats.CPUUsage.PercpuUsage)) * 100.0
    }
    
    // Расчет использования памяти
    memoryUsage := v.MemoryStats.Usage
    memoryLimit := v.MemoryStats.Limit
    
    return &ResourceUsage{
        CPUUsage:    cpuUsage,
        MemoryUsage: memoryUsage,
        MemoryLimit: memoryLimit,
        DiskUsage:   v.StorageStats.Size,
        NetworkRx:   v.Networks["eth0"].RxBytes,
        NetworkTx:   v.Networks["eth0"].TxBytes,
    }, nil
}
```

### Гибридная система
```go
type HybridProvider struct {
    cloudProvider  AIProvider
    localProvider  AIProvider
    currentMode    string
    fallbackMode   string
    logger         *slog.Logger
}

func (hp *HybridProvider) GetResponse(ctx context.Context, message string) (string, error) {
    var provider AIProvider
    
    switch hp.currentMode {
    case "cloud":
        provider = hp.cloudProvider
    case "local":
        provider = hp.localProvider
    default:
        return "", fmt.Errorf("unknown mode: %s", hp.currentMode)
    }
    
    // Попытка получить ответ от текущего провайдера
    response, err := provider.GetResponse(ctx, message)
    if err != nil {
        hp.logger.Error("provider error", "mode", hp.currentMode, "error", err)
        
        // Fallback на другой режим
        if hp.currentMode == "cloud" && hp.localProvider.IsAvailable() {
            hp.currentMode = "local"
            provider = hp.localProvider
            hp.logger.Info("switched to local mode")
        } else if hp.currentMode == "local" && hp.cloudProvider.IsAvailable() {
            hp.currentMode = "cloud"
            provider = hp.cloudProvider
            hp.logger.Info("switched to cloud mode")
        } else {
            return "", fmt.Errorf("all providers failed: %w", err)
        }
        
        // Повторная попытка
        response, err = provider.GetResponse(ctx, message)
        if err != nil {
            return "", fmt.Errorf("fallback provider failed: %w", err)
        }
    }
    
    return response, nil
}
```

## Docker конфигурация

### Dockerfile для локальных моделей
```dockerfile
# Qwen-4B
FROM python:3.9-slim

WORKDIR /app

# Установка зависимостей
RUN pip install torch transformers accelerate

# Копирование модели
COPY models/qwen-4b /app/model

# Создание API сервера
COPY api_server.py /app/

# Открытие порта
EXPOSE 8080

# Запуск сервера
CMD ["python", "api_server.py"]
```

### Docker Compose
```yaml
version: '3.8'

services:
  qwen-4b:
    build: ./docker/qwen
    ports:
      - "8081:8080"
    environment:
      - MODEL_NAME=qwen-4b
      - MAX_TOKENS=512
      - TEMPERATURE=0.7
    volumes:
      - ./models/qwen-4b:/app/model
    deploy:
      resources:
        limits:
          memory: 4G
          cpus: '2.0'
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  mistral-7b:
    build: ./docker/mistral
    ports:
      - "8082:8080"
    environment:
      - MODEL_NAME=mistral-7b
      - MAX_TOKENS=1024
      - TEMPERATURE=0.8
    volumes:
      - ./models/mistral-7b:/app/model
    deploy:
      resources:
        limits:
          memory: 8G
          cpus: '4.0'
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3

  tinyllama-1.1b:
    build: ./docker/tinyllama
    ports:
      - "8083:8080"
    environment:
      - MODEL_NAME=tinyllama-1.1b
      - MAX_TOKENS=256
      - TEMPERATURE=0.9
    volumes:
      - ./models/tinyllama-1.1b:/app/model
    deploy:
      resources:
        limits:
          memory: 2G
          cpus: '1.0'
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3
```

### API сервер для локальных моделей
```python
# api_server.py
from flask import Flask, request, jsonify
import torch
from transformers import AutoTokenizer, AutoModelForCausalLM
import time

app = Flask(__name__)

# Загрузка модели
model_name = os.getenv('MODEL_NAME', 'qwen-4b')
tokenizer = AutoTokenizer.from_pretrained(f'/app/model')
model = AutoModelForCausalLM.from_pretrained(f'/app/model')

@app.route('/health', methods=['GET'])
def health():
    return jsonify({'status': 'healthy'})

@app.route('/chat', methods=['POST'])
def chat():
    data = request.get_json()
    message = data.get('message', '')
    
    start_time = time.time()
    
    # Генерация ответа
    inputs = tokenizer.encode(message, return_tensors='pt')
    with torch.no_grad():
        outputs = model.generate(
            inputs,
            max_length=inputs.shape[1] + int(os.getenv('MAX_TOKENS', 512)),
            temperature=float(os.getenv('TEMPERATURE', 0.7)),
            do_sample=True,
            pad_token_id=tokenizer.eos_token_id
        )
    
    response = tokenizer.decode(outputs[0], skip_special_tokens=True)
    response = response[len(message):].strip()
    
    response_time = time.time() - start_time
    
    return jsonify({
        'response': response,
        'model': model_name,
        'type': 'local',
        'response_time': response_time,
        'tokens_generated': len(tokenizer.encode(response)),
    })

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
```

## Автоматическое масштабирование

### Масштабирование контейнеров
```go
type AutoScaler struct {
    dockerManager *DockerManager
    resourceMonitor *ResourceMonitor
    config       AutoScaleConfig
    logger       *slog.Logger
}

type AutoScaleConfig struct {
    MinInstances int     `json:"min_instances"`
    MaxInstances int     `json:"max_instances"`
    ScaleUpThreshold   float64 `json:"scale_up_threshold"`
    ScaleDownThreshold float64 `json:"scale_down_threshold"`
    CheckInterval      time.Duration `json:"check_interval"`
}

func (as *AutoScaler) Start() {
    ticker := time.NewTicker(as.config.CheckInterval)
    defer ticker.Stop()
    
    for range ticker.C {
        as.checkAndScale()
    }
}

func (as *AutoScaler) checkAndScale() {
    // Получение метрик всех контейнеров
    metrics, err := as.getContainerMetrics()
    if err != nil {
        as.logger.Error("failed to get metrics", "error", err)
        return
    }
    
    // Анализ нагрузки
    avgCPU := as.calculateAverageCPU(metrics)
    avgMemory := as.calculateAverageMemory(metrics)
    
    // Принятие решения о масштабировании
    if avgCPU > as.config.ScaleUpThreshold && len(metrics) < as.config.MaxInstances {
        as.scaleUp()
    } else if avgCPU < as.config.ScaleDownThreshold && len(metrics) > as.config.MinInstances {
        as.scaleDown()
    }
}
```

## Тестирование

### Unit тесты
```go
func TestDockerManager(t *testing.T) {
    // Настройка mock Docker клиента
    mockClient := &MockDockerClient{}
    
    manager := &DockerManager{
        client: mockClient,
        models: make(map[string]*LocalModel),
        logger: slog.Default(),
    }
    
    // Добавление тестовой модели
    model := &LocalModel{
        Name:   "test-model",
        Image:  "test-image",
        Port:   8080,
        Status: "stopped",
    }
    manager.models["test-model"] = model
    
    // Тест запуска модели
    err := manager.StartModel("test-model")
    assert.NoError(t, err)
    assert.Equal(t, "running", model.Status)
    assert.NotEmpty(t, model.ContainerID)
}
```

### Интеграционные тесты
```go
func TestDockerIntegration(t *testing.T) {
    if testing.Short() {
        t.Skip("skipping integration test")
    }
    
    // Настройка Docker клиента
    client, err := docker.NewClientWithOpts(docker.FromEnv)
    assert.NoError(t, err)
    
    manager := &DockerManager{
        client: client,
        models: make(map[string]*LocalModel),
        logger: slog.Default(),
    }
    
    // Тест запуска реального контейнера
    model := &LocalModel{
        Name:   "test-container",
        Image:  "hello-world",
        Port:   8080,
        Status: "stopped",
    }
    
    err = manager.StartModel("test-container")
    assert.NoError(t, err)
    
    // Очистка
    defer func() {
        if model.ContainerID != "" {
            client.ContainerRemove(context.Background(), model.ContainerID, types.ContainerRemoveOptions{Force: true})
        }
    }()
}
```