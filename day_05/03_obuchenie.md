# Обучение для Day 5

## Docker в Go

### Установка Docker Go API
```bash
go get github.com/docker/docker
go get github.com/docker/docker/api/types
go get github.com/docker/docker/api/types/container
go get github.com/docker/docker/api/types/network
go get github.com/docker/docker/client
```

### Подключение к Docker
```go
import (
    "github.com/docker/docker/client"
    "github.com/docker/docker/api/types"
)

func main() {
    // Создание Docker клиента
    cli, err := client.NewClientWithOpts(client.FromEnv, client.WithAPIVersionNegotiation())
    if err != nil {
        log.Fatal(err)
    }
    defer cli.Close()
    
    // Проверка подключения
    _, err = cli.Ping(context.Background())
    if err != nil {
        log.Fatal("Не удалось подключиться к Docker:", err)
    }
    
    fmt.Println("Подключение к Docker успешно!")
}
```

### Создание контейнера
```go
func createContainer(cli *client.Client, image string, name string) (string, error) {
    // Конфигурация контейнера
    containerConfig := &container.Config{
        Image: image,
        ExposedPorts: map[nat.Port]struct{}{
            "8080/tcp": {},
        },
        Env: []string{
            "MODEL_NAME=test-model",
            "MAX_TOKENS=512",
            "TEMPERATURE=0.7",
        },
        Cmd: []string{"python", "api_server.py"},
    }
    
    // Конфигурация хоста
    hostConfig := &container.HostConfig{
        PortBindings: map[nat.Port][]nat.PortBinding{
            "8080/tcp": {{
                HostIP:   "0.0.0.0",
                HostPort: "8080",
            }},
        },
        Resources: container.Resources{
            Memory:     2 * 1024 * 1024 * 1024, // 2GB
            NanoCPUs:   2 * 1000000000,         // 2 CPU cores
        },
    }
    
    // Создание контейнера
    resp, err := cli.ContainerCreate(
        context.Background(),
        containerConfig,
        hostConfig,
        nil,
        nil,
        name,
    )
    if err != nil {
        return "", err
    }
    
    return resp.ID, nil
}
```

### Запуск контейнера
```go
func startContainer(cli *client.Client, containerID string) error {
    err := cli.ContainerStart(
        context.Background(),
        containerID,
        types.ContainerStartOptions{},
    )
    if err != nil {
        return err
    }
    
    // Ожидание готовности контейнера
    return waitForContainerReady(cli, containerID)
}

func waitForContainerReady(cli *client.Client, containerID string) error {
    timeout := time.After(30 * time.Second)
    ticker := time.NewTicker(1 * time.Second)
    defer ticker.Stop()
    
    for {
        select {
        case <-timeout:
            return fmt.Errorf("таймаут ожидания готовности контейнера")
        case <-ticker.C:
            if isContainerReady(cli, containerID) {
                return nil
            }
        }
    }
}

func isContainerReady(cli *client.Client, containerID string) bool {
    resp, err := cli.ContainerInspect(context.Background(), containerID)
    if err != nil {
        return false
    }
    
    return resp.State.Running && resp.State.Health != nil && resp.State.Health.Status == "healthy"
}
```

## Мониторинг ресурсов

### Получение статистики контейнера
```go
func getContainerStats(cli *client.Client, containerID string) (*ContainerStats, error) {
    stats, err := cli.ContainerStats(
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
    
    return &ContainerStats{
        CPUUsage:    cpuUsage,
        MemoryUsage: memoryUsage,
        MemoryLimit: memoryLimit,
        DiskUsage:   v.StorageStats.Size,
        NetworkRx:   v.Networks["eth0"].RxBytes,
        NetworkTx:   v.Networks["eth0"].TxBytes,
    }, nil
}
```

### Мониторинг в реальном времени
```go
func monitorContainer(cli *client.Client, containerID string, interval time.Duration) {
    ticker := time.NewTicker(interval)
    defer ticker.Stop()
    
    for range ticker.C {
        stats, err := getContainerStats(cli, containerID)
        if err != nil {
            log.Printf("Ошибка получения статистики: %v", err)
            continue
        }
        
        log.Printf("CPU: %.2f%%, Memory: %d/%d MB", 
                  stats.CPUUsage, 
                  stats.MemoryUsage/1024/1024, 
                  stats.MemoryLimit/1024/1024)
        
        // Проверка лимитов
        if stats.CPUUsage > 90.0 {
            log.Printf("Предупреждение: высокое использование CPU: %.2f%%", stats.CPUUsage)
        }
        
        if float64(stats.MemoryUsage)/float64(stats.MemoryLimit) > 0.9 {
            log.Printf("Предупреждение: высокое использование памяти: %.2f%%", 
                      float64(stats.MemoryUsage)/float64(stats.MemoryLimit)*100)
        }
    }
}
```

## Управление контейнерами

### Список контейнеров
```go
func listContainers(cli *client.Client) ([]types.Container, error) {
    containers, err := cli.ContainerList(
        context.Background(),
        types.ContainerListOptions{
            All: true,
        },
    )
    if err != nil {
        return nil, err
    }
    
    return containers, nil
}
```

### Остановка контейнера
```go
func stopContainer(cli *client.Client, containerID string) error {
    timeout := 30 * time.Second
    err := cli.ContainerStop(
        context.Background(),
        containerID,
        &timeout,
    )
    if err != nil {
        return err
    }
    
    return nil
}
```

### Удаление контейнера
```go
func removeContainer(cli *client.Client, containerID string) error {
    err := cli.ContainerRemove(
        context.Background(),
        containerID,
        types.ContainerRemoveOptions{
            Force: true,
        },
    )
    if err != nil {
        return err
    }
    
    return nil
}
```

## Docker Compose

### Создание docker-compose.yml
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
```

### Управление через Docker Compose
```go
func startDockerCompose(composeFile string) error {
    cmd := exec.Command("docker-compose", "-f", composeFile, "up", "-d")
    cmd.Stdout = os.Stdout
    cmd.Stderr = os.Stderr
    
    return cmd.Run()
}

func stopDockerCompose(composeFile string) error {
    cmd := exec.Command("docker-compose", "-f", composeFile, "down")
    cmd.Stdout = os.Stdout
    cmd.Stderr = os.Stderr
    
    return cmd.Run()
}

func getDockerComposeStatus(composeFile string) (string, error) {
    cmd := exec.Command("docker-compose", "-f", composeFile, "ps")
    output, err := cmd.Output()
    if err != nil {
        return "", err
    }
    
    return string(output), nil
}
```

## API сервер для локальных моделей

### Создание API сервера
```python
# api_server.py
from flask import Flask, request, jsonify
import torch
from transformers import AutoTokenizer, AutoModelForCausalLM
import time
import os

app = Flask(__name__)

# Загрузка модели
model_name = os.getenv('MODEL_NAME', 'qwen-4b')
tokenizer = AutoTokenizer.from_pretrained(f'/app/model')
model = AutoModelForCausalLM.from_pretrained(f'/app/model')

@app.route('/health', methods=['GET'])
def health():
    return jsonify({'status': 'healthy', 'model': model_name})

@app.route('/chat', methods=['POST'])
def chat():
    data = request.get_json()
    message = data.get('message', '')
    
    if not message:
        return jsonify({'error': 'Сообщение не может быть пустым'}), 400
    
    start_time = time.time()
    
    try:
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
    
    except Exception as e:
        return jsonify({'error': str(e)}), 500

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=8080)
```

### Dockerfile для модели
```dockerfile
FROM python:3.9-slim

WORKDIR /app

# Установка зависимостей
RUN pip install torch transformers accelerate flask

# Копирование модели
COPY models/qwen-4b /app/model

# Создание API сервера
COPY api_server.py /app/

# Открытие порта
EXPOSE 8080

# Запуск сервера
CMD ["python", "api_server.py"]
```

## Гибридная система

### Переключение между провайдерами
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
        return "", fmt.Errorf("неизвестный режим: %s", hp.currentMode)
    }
    
    // Попытка получить ответ от текущего провайдера
    response, err := provider.GetResponse(ctx, message)
    if err != nil {
        hp.logger.Error("ошибка провайдера", "mode", hp.currentMode, "error", err)
        
        // Fallback на другой режим
        if hp.currentMode == "cloud" && hp.localProvider.IsAvailable() {
            hp.currentMode = "local"
            provider = hp.localProvider
            hp.logger.Info("переключен на локальный режим")
        } else if hp.currentMode == "local" && hp.cloudProvider.IsAvailable() {
            hp.currentMode = "cloud"
            provider = hp.cloudProvider
            hp.logger.Info("переключен на облачный режим")
        } else {
            return "", fmt.Errorf("все провайдеры недоступны: %w", err)
        }
        
        // Повторная попытка
        response, err = provider.GetResponse(ctx, message)
        if err != nil {
            return "", fmt.Errorf("резервный провайдер не сработал: %w", err)
        }
    }
    
    return response, nil
}
```

### Проверка доступности
```go
func (hp *HybridProvider) CheckAvailability() map[string]bool {
    availability := make(map[string]bool)
    
    availability["cloud"] = hp.cloudProvider.IsAvailable()
    availability["local"] = hp.localProvider.IsAvailable()
    
    return availability
}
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
        as.logger.Error("ошибка получения метрик", "error", err)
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
        t.Skip("пропуск интеграционного теста")
    }
    
    // Настройка Docker клиента
    cli, err := client.NewClientWithOpts(client.FromEnv)
    assert.NoError(t, err)
    
    manager := &DockerManager{
        client: cli,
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
            cli.ContainerRemove(context.Background(), model.ContainerID, types.ContainerRemoveOptions{Force: true})
        }
    }()
}
```

## Безопасность

### Ограничение ресурсов
```go
func createSecureContainer(cli *client.Client, image string, name string) (string, error) {
    containerConfig := &container.Config{
        Image: image,
        ExposedPorts: map[nat.Port]struct{}{
            "8080/tcp": {},
        },
        Env: []string{
            "MODEL_NAME=secure-model",
        },
        User: "1000:1000", // Запуск от непривилегированного пользователя
    }
    
    hostConfig := &container.HostConfig{
        PortBindings: map[nat.Port][]nat.PortBinding{
            "8080/tcp": {{
                HostIP:   "127.0.0.1", // Только локальный доступ
                HostPort: "8080",
            }},
        },
        Resources: container.Resources{
            Memory:     2 * 1024 * 1024 * 1024, // 2GB
            NanoCPUs:   2 * 1000000000,         // 2 CPU cores
        },
        SecurityOpt: []string{
            "no-new-privileges:true",
        },
        ReadonlyRootfs: true, // Только для чтения
    }
    
    resp, err := cli.ContainerCreate(
        context.Background(),
        containerConfig,
        hostConfig,
        nil,
        nil,
        name,
    )
    if err != nil {
        return "", err
    }
    
    return resp.ID, nil
}
```

### Мониторинг безопасности
```go
func monitorSecurity(cli *client.Client, containerID string) {
    // Проверка процессов в контейнере
    exec, err := cli.ContainerExecCreate(
        context.Background(),
        containerID,
        types.ExecConfig{
            Cmd: []string{"ps", "aux"},
        },
    )
    if err != nil {
        log.Printf("Ошибка проверки процессов: %v", err)
        return
    }
    
    // Анализ логов на подозрительную активность
    logs, err := cli.ContainerLogs(
        context.Background(),
        containerID,
        types.ContainerLogsOptions{
            ShowStdout: true,
            ShowStderr: true,
            Since:      "1h",
        },
    )
    if err != nil {
        log.Printf("Ошибка получения логов: %v", err)
        return
    }
    defer logs.Close()
    
    // Анализ логов...
}
```