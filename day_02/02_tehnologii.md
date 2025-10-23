# Технологии для Day 2

## Основные технологии

### Go 1.25+
- **Последняя стабильная версия** - используем новейшие возможности
- **Улучшенная производительность** - оптимизации компилятора
- **Новые стандартные библиотеки** - расширенная функциональность

### encoding/json
- **Стандартная библиотека** - встроенная JSON обработка
- **Маршалинг/анмаршалинг** - сериализация структур
- **Теги** - управление полями JSON
- **Производительность** - оптимизированная работа

### viper
- **Управление конфигурацией** - множественные источники
- **Переменные окружения** - автоматическое связывание
- **YAML/JSON поддержка** - гибкие форматы
- **Валидация** - проверка обязательных полей

### Strategy Pattern
- **Паттерн проектирования** - переключение алгоритмов
- **Интерфейсы** - абстракция поведения
- **Расширяемость** - легкое добавление новых API
- **Тестируемость** - изоляция компонентов

### HTTP клиент
- **net/http** - стандартный HTTP клиент
- **Context поддержка** - для таймаутов и отмены
- **Простота использования** - минимальная настройка
- **Производительность** - оптимизированная работа

## Архитектурные решения

### Strategy Pattern для API
```go
type AIProvider interface {
    Name() string
    GetResponse(ctx context.Context, message string) (string, error)
    IsAvailable() bool
}

type PerplexityProvider struct {
    apiKey string
    client *http.Client
}

type ChadGPTProvider struct {
    apiKey string
    client *http.Client
}
```

### Конфигурация API
```go
type APIConfig struct {
    Perplexity PerplexityConfig `mapstructure:"perplexity"`
    ChadGPT    ChadGPTConfig    `mapstructure:"chadgpt"`
}

type PerplexityConfig struct {
    APIKey  string `mapstructure:"api_key"`
    Model   string `mapstructure:"model"`
    BaseURL string `mapstructure:"base_url"`
    Timeout string `mapstructure:"timeout"`
}

type ChadGPTConfig struct {
    APIKey  string `mapstructure:"api_key"`
    Model   string `mapstructure:"model"`
    BaseURL string `mapstructure:"base_url"`
    Timeout string `mapstructure:"timeout"`
}
```

### JSON ответы
```go
type ChatResponse struct {
    Response  string    `json:"response"`
    API       string    `json:"api"`
    Timestamp time.Time `json:"timestamp"`
    Model     string    `json:"model"`
}

type JSONModeResponse struct {
    Response  string            `json:"response"`
    API       string            `json:"api"`
    Timestamp time.Time         `json:"timestamp"`
    Model     string            `json:"model"`
    Metadata  map[string]string `json:"metadata,omitempty"`
}
```

### Переключение API
```go
type APIManager struct {
    providers    map[string]AIProvider
    current      AIProvider
    jsonMode     bool
    logger       *slog.Logger
}

func (m *APIManager) SwitchProvider(name string) error {
    provider, exists := m.providers[name]
    if !exists {
        return fmt.Errorf("provider %s not found", name)
    }
    
    if !provider.IsAvailable() {
        return fmt.Errorf("provider %s is not available", name)
    }
    
    m.current = provider
    m.logger.Info("switched provider", "provider", name)
    return nil
}
```

### Обработка ошибок
```go
func (m *APIManager) GetResponse(ctx context.Context, message string) (string, error) {
    if m.current == nil {
        return "", fmt.Errorf("no active provider")
    }
    
    response, err := m.current.GetResponse(ctx, message)
    if err != nil {
        m.logger.Error("provider error", "provider", m.current.Name(), "error", err)
        
        // Попытка переключения на другой провайдер
        for name, provider := range m.providers {
            if provider != m.current && provider.IsAvailable() {
                m.current = provider
                m.logger.Info("switched to fallback provider", "provider", name)
                
                response, err = provider.GetResponse(ctx, message)
                if err == nil {
                    break
                }
            }
        }
        
        if err != nil {
            return "", fmt.Errorf("all providers failed: %w", err)
        }
    }
    
    return response, nil
}
```

## Конфигурация

### config.yaml
```yaml
perplexity:
  api_key: "${PERPLEXITY_API_KEY}"
  model: "sonar-pro"
  base_url: "https://api.perplexity.ai/chat/completions"
  timeout: "30s"

chadgpt:
  api_key: "${CHADGPT_API_KEY}"
  model: "gpt-4"
  base_url: "https://api.chadgpt.com/v1/chat/completions"
  timeout: "30s"

default_provider: "perplexity"
json_mode: false
```

### Загрузка конфигурации
```go
func LoadConfig() (*APIConfig, error) {
    viper.SetConfigName("config")
    viper.SetConfigType("yaml")
    viper.AddConfigPath(".")
    
    // Установка значений по умолчанию
    viper.SetDefault("perplexity.model", "sonar-pro")
    viper.SetDefault("perplexity.timeout", "30s")
    viper.SetDefault("chadgpt.model", "gpt-4")
    viper.SetDefault("chadggpt.timeout", "30s")
    viper.SetDefault("default_provider", "perplexity")
    viper.SetDefault("json_mode", false)
    
    if err := viper.ReadInConfig(); err != nil {
        return nil, fmt.Errorf("failed to read config: %w", err)
    }
    
    var config APIConfig
    if err := viper.Unmarshal(&config); err != nil {
        return nil, fmt.Errorf("failed to unmarshal config: %w", err)
    }
    
    return &config, nil
}
```

## Тестирование

### Unit тесты
```go
func TestAPIManager(t *testing.T) {
    // Настройка mock провайдеров
    mockPerplexity := &MockProvider{name: "perplexity", available: true}
    mockChadGPT := &MockProvider{name: "chadgpt", available: true}
    
    manager := &APIManager{
        providers: map[string]AIProvider{
            "perplexity": mockPerplexity,
            "chadgpt":    mockChadGPT,
        },
        current: mockPerplexity,
        logger:  slog.Default(),
    }
    
    // Тест переключения провайдеров
    err := manager.SwitchProvider("chadgpt")
    assert.NoError(t, err)
    assert.Equal(t, "chadgpt", manager.GetCurrentProvider().Name())
    
    // Тест fallback
    mockPerplexity.available = false
    mockChadGPT.available = false
    
    _, err = manager.GetResponse(context.Background(), "test")
    assert.Error(t, err)
    assert.Contains(t, err.Error(), "all providers failed")
}
```

### Интеграционные тесты
```go
func TestAPIProviders(t *testing.T) {
    if testing.Short() {
        t.Skip("skipping integration test")
    }
    
    config := &APIConfig{
        Perplexity: PerplexityConfig{
            APIKey:  os.Getenv("PERPLEXITY_API_KEY"),
            Model:   "sonar-pro",
            BaseURL: "https://api.perplexity.ai/chat/completions",
            Timeout: "30s",
        },
    }
    
    manager := NewAPIManager(config, slog.Default())
    
    // Тест получения ответа
    ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
    defer cancel()
    
    response, err := manager.GetResponse(ctx, "Привет!")
    assert.NoError(t, err)
    assert.NotEmpty(t, response)
}
```

## Производительность

### Оптимизации
- **Connection pooling** - переиспользование соединений
- **Caching** - кэширование ответов
- **Parallel requests** - параллельные запросы
- **Timeout management** - управление таймаутами

### Мониторинг
- **Provider metrics** - метрики провайдеров
- **Response times** - время ответа
- **Error rates** - частота ошибок
- **Success rates** - частота успешных запросов

## Безопасность

### Валидация API ключей
```go
func validateAPIKey(apiKey string) error {
    if apiKey == "" {
        return fmt.Errorf("API key cannot be empty")
    }
    
    if len(apiKey) < 10 {
        return fmt.Errorf("API key too short")
    }
    
    return nil
}
```

### Ограничения запросов
```go
type RateLimiter struct {
    requests map[string][]time.Time
    mutex    sync.RWMutex
    limit    int
    window   time.Duration
}

func (rl *RateLimiter) IsAllowed(key string) bool {
    rl.mutex.Lock()
    defer rl.mutex.Unlock()
    
    now := time.Now()
    cutoff := now.Add(-rl.window)
    
    // Очистка старых запросов
    requests := rl.requests[key]
    for i, reqTime := range requests {
        if reqTime.After(cutoff) {
            rl.requests[key] = requests[i:]
            break
        }
    }
    
    // Проверка лимита
    if len(rl.requests[key]) >= rl.limit {
        return false
    }
    
    // Добавление нового запроса
    rl.requests[key] = append(rl.requests[key], now)
    return true
}
```