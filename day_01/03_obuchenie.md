# Обучение для Day 1

## Основы Go

### Структуры и методы
```go
type PerplexityService struct {
    client *http.Client
    apiKey string
    logger *slog.Logger
}

func (s *PerplexityService) GetEmperorResponse(ctx context.Context, message string) (string, error) {
    // Реализация
}
```

### Интерфейсы
```go
type MessageService interface {
    GetResponse(ctx context.Context, message string) (string, error)
}
```

### Обработка ошибок
```go
response, err := service.GetEmperorResponse(ctx, message)
if err != nil {
    return fmt.Errorf("failed to get response: %w", err)
}
```

## Работа с HTTP клиентом

### Создание запроса
```go
req, err := http.NewRequestWithContext(ctx, "POST", url, bytes.NewBuffer(jsonData))
if err != nil {
    return err
}
```

### Установка заголовков
```go
req.Header.Set("Content-Type", "application/json")
req.Header.Set("Authorization", "Bearer "+apiKey)
```

### Выполнение запроса
```go
resp, err := client.Do(req)
if err != nil {
    return err
}
defer resp.Body.Close()
```

### Чтение ответа
```go
body, err := io.ReadAll(resp.Body)
if err != nil {
    return err
}
```

## JSON encoding/decoding

### Структуры для JSON
```go
type ChatRequest struct {
    Model    string    `json:"model"`
    Messages []Message `json:"messages"`
}

type Message struct {
    Role    string `json:"role"`
    Content string `json:"content"`
}
```

### Маршалинг
```go
jsonData, err := json.Marshal(request)
if err != nil {
    return err
}
```

### Демаршалинг
```go
var response ChatResponse
err := json.Unmarshal(body, &response)
if err != nil {
    return err
}
```

## Structured logging с slog

### Настройка логгера
```go
logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{
    Level: slog.LevelInfo,
}))
```

### Логирование событий
```go
logger.Info("API request sent", "url", url, "model", model)
logger.Error("API request failed", "error", err, "status", statusCode)
```

### Контекстное логирование
```go
ctx := context.WithValue(context.Background(), "request_id", "123")
logger.InfoContext(ctx, "Processing request", "user", "palpatine")
```

## TUI с bubbletea

### Основная модель
```go
type Model struct {
    service  *service.PerplexityService
    messages []Message
    input    string
    loading  bool
}
```

### Инициализация
```go
func (m Model) Init() tea.Cmd {
    return nil
}
```

### Обработка событий
```go
func (m Model) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
    switch msg := msg.(type) {
    case tea.KeyMsg:
        switch msg.String() {
        case "enter":
            return m, m.sendMessage()
        case "ctrl+c":
            return m, tea.Quit
        }
    case responseMsg:
        m.loading = false
        m.messages = append(m.messages, Message{Text: msg.response})
    }
    return m, nil
}
```

### Рендеринг
```go
func (m Model) View() string {
    var content strings.Builder
    // Рендеринг интерфейса
    return content.String()
}
```

### Запуск программы
```go
p := tea.NewProgram(model, tea.WithAltScreen())
if _, err := p.Run(); err != nil {
    log.Fatal(err)
}
```

## Тестирование с testify

### Основные assertions
```go
assert.Equal(t, expected, actual)
assert.NoError(t, err)
assert.Contains(t, text, substring)
assert.Len(t, slice, expectedLength)
```

### Mock HTTP сервер
```go
server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
    w.WriteHeader(http.StatusOK)
    w.Write([]byte(`{"choices":[{"message":{"content":"response"}}]}`))
}))
defer server.Close()
```

### Тестирование сервиса
```go
func TestPerplexityService_GetEmperorResponse(t *testing.T) {
    service := NewPerplexityService(config, logger)
    response, err := service.GetEmperorResponse(ctx, "test message")
    
    assert.NoError(t, err)
    assert.NotEmpty(t, response)
}
```

## Конфигурация с viper

### Загрузка конфигурации
```go
viper.SetConfigName("config")
viper.SetConfigType("yaml")
viper.AddConfigPath(".")
viper.AutomaticEnv()
```

### Установка значений по умолчанию
```go
viper.SetDefault("perplexity.model", "llama-3.1-sonar-small-128k-online")
viper.SetDefault("perplexity.timeout", "30s")
```

### Чтение конфигурации
```go
var config Config
err := viper.Unmarshal(&config)
if err != nil {
    return err
}
```

## Обработка ошибок

### Типы ошибок
```go
type APIError struct {
    Message string `json:"message"`
    Type    string `json:"type"`
    Code    string `json:"code"`
}
```

### Проверка статуса ответа
```go
if resp.StatusCode != http.StatusOK {
    return fmt.Errorf("API request failed with status %d", resp.StatusCode)
}
```

### Обработка API ошибок
```go
if chatResp.Error != nil {
    return fmt.Errorf("API error: %s", chatResp.Error.Message)
}
```

## Context и таймауты

### Создание контекста с таймаутом
```go
ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
defer cancel()
```

### Передача контекста в HTTP запрос
```go
req, err := http.NewRequestWithContext(ctx, "POST", url, body)
```

### Проверка отмены
```go
select {
case <-ctx.Done():
    return ctx.Err()
default:
    // Продолжить выполнение
}
```

## Регулярные выражения

### Очистка ответов
```go
linkRegex := regexp.MustCompile(`\[\d+\]`)
cleaned := linkRegex.ReplaceAllString(content, "")
```

### Удаление лишних пробелов
```go
cleaned = strings.TrimSpace(cleaned)
cleaned = regexp.MustCompile(`\n\s*\n`).ReplaceAllString(cleaned, "\n")
```

## Лучшие практики

### Именование
- **Пакеты** - короткие, описательные имена
- **Функции** - глаголы, начинающиеся с заглавной буквы для экспорта
- **Переменные** - короткие, но понятные имена

### Структура кода
- **Один файл - одна ответственность**
- **Короткие функции** - до 20 строк
- **Явные зависимости** - передача через параметры

### Обработка ошибок
- **Всегда проверяйте ошибки**
- **Используйте fmt.Errorf с %w** для wrapping
- **Логируйте ошибки с контекстом**

### Тестирование
- **Покрытие тестами** - минимум 80%
- **Тестируйте граничные случаи**
- **Используйте table-driven tests**
