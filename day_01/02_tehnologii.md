# Технологии для Day 1

## Основные технологии

### Go 1.25+
- **Последняя стабильная версия** - используем новейшие возможности
- **Улучшенная производительность** - оптимизации компилятора
- **Новые стандартные библиотеки** - расширенная функциональность

### net/http
- **Стандартный HTTP клиент** - без внешних зависимостей
- **Context поддержка** - для таймаутов и отмены
- **Простота использования** - минимальная настройка

### viper
- **Управление конфигурацией** - множественные источники
- **Переменные окружения** - автоматическое связывание
- **YAML/JSON поддержка** - гибкие форматы
- **Валидация** - проверка обязательных полей

### slog (Structured Logging)
- **Стандартная библиотека** - встроенная в Go 1.21+
- **Structured logging** - структурированные логи
- **Производительность** - оптимизированная работа
- **Гибкость** - различные форматы вывода

### bufio.Scanner
- **Стандартная библиотека** - встроенная в Go
- **Простота использования** - минимальная настройка
- **Надежность** - проверенное решение
- **Производительность** - оптимизированная работа

### testify
- **Тестирование** - assertions и mocking
- **Простота использования** - понятный API
- **Богатая функциональность** - множество helpers
- **Производительность** - быстрые тесты

## Архитектурные решения

### Чистая архитектура
```
cmd/terminal-chat/     # Точка входа
├── internal/
│   ├── config/        # Конфигурация
│   ├── service/       # Бизнес-логика
│   ├── ui/           # Пользовательский интерфейс
│   └── model/         # Модели данных
```

### Разделение ответственности
- **config** - загрузка и валидация конфигурации
- **service** - бизнес-логика и API вызовы
- **ui** - пользовательский интерфейс
- **model** - структуры данных

### Dependency Injection
- **Простая инициализация** - без сложных DI контейнеров
- **Явные зависимости** - понятная структура
- **Тестируемость** - легкое мокирование

## Конфигурация

### Источники конфигурации
1. **Переменные окружения** (высший приоритет)
2. **config.yaml** файл
3. **Значения по умолчанию**

### Пример config.yaml
```yaml
perplexity:
  api_key: "your_api_key"
  model: "llama-3.1-sonar-small-128k-online"
  timeout: "30s"
  base_url: "https://api.perplexity.ai/chat/completions"

logging:
  level: "info"
  format: "json"
```

### Переменные окружения
```bash
export PERPLEXITY_API_KEY="your_api_key_here"
export PERPLEXITY_MODEL="llama-3.1-sonar-small-128k-online"
export PERPLEXITY_TIMEOUT="30s"
export LOGGING_LEVEL="info"
export LOGGING_FORMAT="json"
```

## HTTP клиент

### Настройка клиента
```go
client := &http.Client{
    Timeout: 30 * time.Second,
}
```

### Обработка запросов
```go
req, err := http.NewRequestWithContext(ctx, "POST", url, body)
req.Header.Set("Authorization", "Bearer "+apiKey)
resp, err := client.Do(req)
```

### Обработка ошибок
```go
if resp.StatusCode != http.StatusOK {
    return fmt.Errorf("API request failed with status %d", resp.StatusCode)
}
```

## CLI интерфейс

### Основные компоненты
```go
type CLI struct {
    service *service.PerplexityService
    scanner *bufio.Scanner
}
```

### Обработка команд
```go
func (cli *CLI) handleCommand(input string) bool {
    switch strings.ToLower(input) {
    case "/exit", "/quit", "/q":
        // Выход из программы
    case "/help":
        // Показать помощь
    case "/clear":
        // Очистить экран
    }
}
```

### Отправка сообщений
```go
func (cli *CLI) sendMessage(message string) {
    // Показать индикатор загрузки
    // Отправить запрос к API
    // Вывести ответ
}
```

## Логирование

### Настройка логгера
```go
logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{
    Level: slog.LevelInfo,
}))
```

### Структурированные логи
```go
logger.Info("API request sent", "url", url, "model", model)
logger.Error("API request failed", "error", err, "status", statusCode)
```

## Тестирование

### Unit тесты
```go
func TestPerplexityService_GetEmperorResponse(t *testing.T) {
    // Настройка mock сервера
    server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        // Mock response
    }))
    defer server.Close()
    
    // Тестирование
    response, err := service.GetEmperorResponse(ctx, "test message")
    assert.NoError(t, err)
    assert.Contains(t, response, "expected content")
}
```

### Покрытие тестами
```bash
go test -cover ./...
go test -coverprofile=coverage.out ./...
go tool cover -html=coverage.out
```

## Производительность

### Оптимизации
- **Connection pooling** - переиспользование соединений
- **Context timeouts** - контроль времени выполнения
- **Memory management** - эффективное использование памяти
- **Goroutines** - параллельная обработка

### Мониторинг
- **Structured logging** - для анализа
- **Metrics** - сбор метрик
- **Profiling** - профилирование производительности

## Безопасность

### API ключи
- **Переменные окружения** - не в коде
- **Валидация** - проверка наличия ключей
- **Логирование** - без вывода ключей

### Обработка ошибок
- **Graceful degradation** - корректная обработка ошибок
- **User feedback** - понятные сообщения пользователю
- **Logging** - детальное логирование ошибок
