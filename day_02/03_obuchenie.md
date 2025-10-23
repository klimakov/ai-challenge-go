# Обучение для Day 2

## JSON обработка в Go

### Основы JSON

#### Маршалинг (сериализация)
```go
type Person struct {
    Name string `json:"name"`
    Age  int    `json:"age"`
}

func main() {
    person := Person{Name: "Иван", Age: 30}
    
    // Преобразование в JSON
    jsonData, err := json.Marshal(person)
    if err != nil {
        log.Fatal(err)
    }
    
    fmt.Println(string(jsonData))
    // Вывод: {"name":"Иван","age":30}
}
```

#### Анмаршалинг (десериализация)
```go
func main() {
    jsonData := `{"name":"Иван","age":30}`
    
    var person Person
    err := json.Unmarshal([]byte(jsonData), &person)
    if err != nil {
        log.Fatal(err)
    }
    
    fmt.Printf("Имя: %s, Возраст: %d\n", person.Name, person.Age)
}
```

#### Теги JSON
```go
type User struct {
    ID       int    `json:"id"`
    Username string `json:"username"`
    Email    string `json:"email,omitempty"`        // Пропускать если пустое
    Password string `json:"-"`                      // Исключить из JSON
    Created  time.Time `json:"created_at,string"`   // Преобразовать в строку
}
```

### Структурированные ответы

#### Создание JSON ответов
```go
type ChatResponse struct {
    Response  string    `json:"response"`
    API       string    `json:"api"`
    Timestamp time.Time `json:"timestamp"`
    Model     string    `json:"model"`
    Metadata  map[string]interface{} `json:"metadata,omitempty"`
}

func createJSONResponse(response, api, model string) *ChatResponse {
    return &ChatResponse{
        Response:  response,
        API:       api,
        Timestamp: time.Now(),
        Model:     model,
        Metadata: map[string]interface{}{
            "version": "1.0",
            "format":  "json",
        },
    }
}
```

#### Форматированный вывод JSON
```go
func printJSONResponse(response *ChatResponse) {
    jsonData, err := json.MarshalIndent(response, "", "  ")
    if err != nil {
        log.Printf("Ошибка маршалинга: %v", err)
        return
    }
    
    fmt.Println(string(jsonData))
}
```

## Strategy Pattern

### Определение интерфейса
```go
type AIProvider interface {
    Name() string
    GetResponse(ctx context.Context, message string) (string, error)
    IsAvailable() bool
}
```

### Реализация провайдеров
```go
type PerplexityProvider struct {
    apiKey string
    client *http.Client
    baseURL string
}

func (p *PerplexityProvider) Name() string {
    return "perplexity"
}

func (p *PerplexityProvider) IsAvailable() bool {
    // Проверка доступности API
    ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
    defer cancel()
    
    req, err := http.NewRequestWithContext(ctx, "GET", p.baseURL+"/health", nil)
    if err != nil {
        return false
    }
    
    resp, err := p.client.Do(req)
    if err != nil {
        return false
    }
    defer resp.Body.Close()
    
    return resp.StatusCode == http.StatusOK
}

func (p *PerplexityProvider) GetResponse(ctx context.Context, message string) (string, error) {
    // Реализация получения ответа от Perplexity
    // ...
}
```

### Менеджер провайдеров
```go
type APIManager struct {
    providers map[string]AIProvider
    current   AIProvider
    jsonMode  bool
    logger    *slog.Logger
}

func (m *APIManager) SwitchProvider(name string) error {
    provider, exists := m.providers[name]
    if !exists {
        return fmt.Errorf("провайдер %s не найден", name)
    }
    
    if !provider.IsAvailable() {
        return fmt.Errorf("провайдер %s недоступен", name)
    }
    
    m.current = provider
    m.logger.Info("переключен провайдер", "provider", name)
    return nil
}
```

## Конфигурация с Viper

### Установка Viper
```bash
go get github.com/spf13/viper
```

### Базовая конфигурация
```go
import "github.com/spf13/viper"

func LoadConfig() (*Config, error) {
    viper.SetConfigName("config")
    viper.SetConfigType("yaml")
    viper.AddConfigPath(".")
    
    // Установка значений по умолчанию
    viper.SetDefault("perplexity.model", "sonar-pro")
    viper.SetDefault("perplexity.timeout", "30s")
    viper.SetDefault("chadgpt.model", "gpt-4")
    viper.SetDefault("default_provider", "perplexity")
    
    if err := viper.ReadInConfig(); err != nil {
        return nil, fmt.Errorf("ошибка чтения конфигурации: %w", err)
    }
    
    var config Config
    if err := viper.Unmarshal(&config); err != nil {
        return nil, fmt.Errorf("ошибка парсинга конфигурации: %w", err)
    }
    
    return &config, nil
}
```

### Переменные окружения
```go
func setupEnvironmentVariables() {
    // Автоматическое связывание переменных окружения
    viper.AutomaticEnv()
    viper.SetEnvPrefix("CHAT")
    
    // Ручное связывание
    viper.BindEnv("perplexity.api_key", "PERPLEXITY_API_KEY")
    viper.BindEnv("chadgpt.api_key", "CHADGPT_API_KEY")
}
```

### YAML конфигурация
```yaml
# config.yaml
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

## HTTP клиент

### Создание клиента
```go
func createHTTPClient(timeout time.Duration) *http.Client {
    return &http.Client{
        Timeout: timeout,
        Transport: &http.Transport{
            MaxIdleConns:        100,
            MaxIdleConnsPerHost: 10,
            IdleConnTimeout:     90 * time.Second,
        },
    }
}
```

### Отправка запросов
```go
func sendRequest(client *http.Client, url string, data interface{}) (*http.Response, error) {
    jsonData, err := json.Marshal(data)
    if err != nil {
        return nil, err
    }
    
    req, err := http.NewRequest("POST", url, bytes.NewBuffer(jsonData))
    if err != nil {
        return nil, err
    }
    
    req.Header.Set("Content-Type", "application/json")
    req.Header.Set("Authorization", "Bearer "+apiKey)
    
    return client.Do(req)
}
```

### Обработка ответов
```go
func handleResponse(resp *http.Response) (string, error) {
    defer resp.Body.Close()
    
    if resp.StatusCode != http.StatusOK {
        body, _ := io.ReadAll(resp.Body)
        return "", fmt.Errorf("API ошибка: %s", string(body))
    }
    
    var response struct {
        Choices []struct {
            Message struct {
                Content string `json:"content"`
            } `json:"message"`
        } `json:"choices"`
    }
    
    if err := json.NewDecoder(resp.Body).Decode(&response); err != nil {
        return "", err
    }
    
    if len(response.Choices) == 0 {
        return "", fmt.Errorf("пустой ответ от API")
    }
    
    return response.Choices[0].Message.Content, nil
}
```

## Обработка ошибок

### Graceful fallback
```go
func (m *APIManager) GetResponseWithFallback(ctx context.Context, message string) (string, error) {
    if m.current == nil {
        return "", fmt.Errorf("нет активного провайдера")
    }
    
    // Попытка получить ответ от текущего провайдера
    response, err := m.current.GetResponse(ctx, message)
    if err != nil {
        m.logger.Error("ошибка провайдера", "provider", m.current.Name(), "error", err)
        
        // Поиск доступного провайдера
        for name, provider := range m.providers {
            if provider != m.current && provider.IsAvailable() {
                m.current = provider
                m.logger.Info("переключен на резервный провайдер", "provider", name)
                
                response, err = provider.GetResponse(ctx, message)
                if err == nil {
                    break
                }
            }
        }
        
        if err != nil {
            return "", fmt.Errorf("все провайдеры недоступны: %w", err)
        }
    }
    
    return response, nil
}
```

### Кастомные ошибки
```go
var (
    ErrProviderNotFound    = errors.New("провайдер не найден")
    ErrProviderUnavailable = errors.New("провайдер недоступен")
    ErrNoProviders        = errors.New("нет доступных провайдеров")
    ErrInvalidResponse    = errors.New("неверный ответ от API")
)

func (m *APIManager) GetResponse(ctx context.Context, message string) (string, error) {
    if m.current == nil {
        return "", fmt.Errorf("%w: нет активного провайдера", ErrNoProviders)
    }
    
    if !m.current.IsAvailable() {
        return "", fmt.Errorf("%w: %s", ErrProviderUnavailable, m.current.Name())
    }
    
    response, err := m.current.GetResponse(ctx, message)
    if err != nil {
        return "", fmt.Errorf("ошибка получения ответа: %w", err)
    }
    
    if response == "" {
        return "", fmt.Errorf("%w: пустой ответ", ErrInvalidResponse)
    }
    
    return response, nil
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
    assert.Contains(t, err.Error(), "все провайдеры недоступны")
}
```

### Mock провайдеры
```go
type MockProvider struct {
    name     string
    available bool
    response string
    error    error
}

func (m *MockProvider) Name() string {
    return m.name
}

func (m *MockProvider) IsAvailable() bool {
    return m.available
}

func (m *MockProvider) GetResponse(ctx context.Context, message string) (string, error) {
    if m.error != nil {
        return "", m.error
    }
    return m.response, nil
}
```

### Интеграционные тесты
```go
func TestAPIManagerIntegration(t *testing.T) {
    if testing.Short() {
        t.Skip("пропуск интеграционного теста")
    }
    
    config := &Config{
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

### Кэширование ответов
```go
type ResponseCache struct {
    cache map[string]CachedResponse
    mutex sync.RWMutex
    ttl   time.Duration
}

type CachedResponse struct {
    Response  string
    Timestamp time.Time
}

func (c *ResponseCache) Get(key string) (string, bool) {
    c.mutex.RLock()
    defer c.mutex.RUnlock()
    
    cached, exists := c.cache[key]
    if !exists || time.Since(cached.Timestamp) > c.ttl {
        return "", false
    }
    
    return cached.Response, true
}

func (c *ResponseCache) Set(key, response string) {
    c.mutex.Lock()
    defer c.mutex.Unlock()
    
    c.cache[key] = CachedResponse{
        Response:  response,
        Timestamp: time.Now(),
    }
}
```

### Метрики производительности
```go
type Metrics struct {
    Requests    int64
    Errors      int64
    AvgResponse time.Duration
    LastError   time.Time
}

func (m *Metrics) RecordRequest(duration time.Duration) {
    atomic.AddInt64(&m.Requests, 1)
    atomic.StoreInt64((*int64)(&m.AvgResponse), int64(duration))
}

func (m *Metrics) RecordError() {
    atomic.AddInt64(&m.Errors, 1)
    atomic.StoreInt64((*int64)(&m.LastError), time.Now().Unix())
}
```

## Безопасность

### Валидация входных данных
```go
func validateMessage(message string) error {
    if len(message) == 0 {
        return fmt.Errorf("сообщение не может быть пустым")
    }
    
    if len(message) > 1000 {
        return fmt.Errorf("сообщение слишком длинное")
    }
    
    // Проверка на XSS
    if strings.Contains(message, "<script>") {
        return fmt.Errorf("недопустимые символы в сообщении")
    }
    
    return nil
}
```

### Rate limiting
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