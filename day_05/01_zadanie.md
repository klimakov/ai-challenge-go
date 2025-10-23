# Day 5: Локальные модели

## 🎯 Цель задания

Интегрировать локальные LLM модели (Qwen-4B, Mistral-7B, TinyLlama-1.1B) в терминальный чат, используя Docker, чтобы император Палпатин мог работать без интернета, используя современные Go технологии.

## 📋 Требования к реализации

### Основная функциональность
1. **Локальные модели** - интеграция с Qwen-4B, Mistral-7B, TinyLlama-1.1B
2. **Docker контейнеризация** - изоляция локальных моделей
3. **Гибридная система** - переключение между облачными и локальными API
4. **Мониторинг ресурсов** - отслеживание использования CPU/GPU/памяти
5. **Автоматическое масштабирование** - управление контейнерами

### Технические требования
- Docker и Docker Compose для контейнеризации
- Go для основного приложения
- Docker Go API для управления контейнерами
- Простые метрики ресурсов
- Service discovery

### Пользовательский интерфейс
- Команды переключения: `/local qwen`, `/local mistral`, `/local tinyllama`
- Мониторинг: `/status` - состояние локальных моделей
- Ресурсы: `/resources` - использование CPU/GPU/памяти
- Управление: `/start_model`, `/stop_model`

## 🔧 Структура проекта

```
day_05/
├── terminal-chat/         # Go приложение
│   ├── go.mod
│   ├── cmd/
│   │   └── terminal-chat/
│   │       └── main.go
│   ├── internal/
│   │   ├── service/      # Сервисы
│   │   │   ├── local_model/
│   │   │   ├── docker/
│   │   │   └── resource_monitor/
│   │   ├── config/       # Конфигурация
│   │   │   └── docker.go
│   │   └── dto/          # DTO
│   │       ├── model_status.go
│   │       └── resource_usage.go
│   └── README.md
├── docker/               # Docker конфигурации
│   ├── docker-compose.yml
│   ├── qwen/
│   │   └── Dockerfile
│   ├── mistral/
│   │   └── Dockerfile
│   └── tinyllama/
│       └── Dockerfile
└── models/              # Локальные модели
    ├── qwen-4b/
    ├── mistral-7b/
    └── tinyllama-1.1b/
```

## 🎮 Примеры использования

### Переключение на локальные модели
```
🤔 Ученик: /local qwen
👑 Император: Переключился на локальную модель Qwen-4B. 
             Локальная темная сторона силы активирована.

🤔 Ученик: Что такое сила?
👑 Император: {
  "response": "Сила - это способность влиять на окружающий мир...",
  "model": "qwen-4b",
  "type": "local",
  "response_time": 2.3,
  "tokens_generated": 45,
  "gpu_usage": "15%",
  "memory_usage": "2.1GB"
}
```

### Мониторинг ресурсов
```
🤔 Ученик: /status
👑 Император: {
  "local_models": {
    "qwen-4b": {
      "status": "running",
      "container_id": "qwen_container_123",
      "uptime": "2h 15m",
      "requests_processed": 45,
      "average_response_time": 2.1
    },
    "mistral-7b": {
      "status": "stopped",
      "container_id": null,
      "uptime": "0m",
      "requests_processed": 0,
      "average_response_time": null
    }
  },
  "system_resources": {
    "cpu_usage": "45%",
    "memory_usage": "8.2GB / 16GB",
    "gpu_usage": "25%",
    "disk_usage": "12.3GB / 100GB"
  }
}
```

### Управление контейнерами
```
🤔 Ученик: /start_model mistral
👑 Император: Запускаю контейнер Mistral-7B...
             Контейнер успешно запущен. Время инициализации: 45 секунд.
             Модель готова к использованию.

🤔 Ученик: /stop_model qwen
👑 Император: Останавливаю контейнер Qwen-4B...
             Контейнер успешно остановлен. Освобождено 2.1GB памяти.
```

## ✅ Критерии успешного выполнения

1. **Функциональность**:
   - [ ] Локальные модели запускаются в Docker
   - [ ] Переключение между моделями работает
   - [ ] Мониторинг ресурсов функционирует
   - [ ] Управление контейнерами автоматизировано

2. **Качество кода**:
   - [ ] Docker Go API для управления контейнерами
   - [ ] Service discovery
   - [ ] Простые метрики ресурсов
   - [ ] Comprehensive error handling
   - [ ] Unit и integration тесты

3. **Пользовательский опыт**:
   - [ ] Интуитивные команды управления
   - [ ] Понятный мониторинг ресурсов
   - [ ] Автоматическое управление контейнерами
   - [ ] Graceful fallback при ошибках

## 🚀 Дополнительные возможности

- Реализовать автоматическое масштабирование контейнеров
- Добавить веб-интерфейс для мониторинга
- Создать систему балансировки нагрузки
- Добавить автоматическое обновление моделей

## 📚 Полезные ресурсы

- [Docker Go API](https://github.com/docker/docker-go)
- [Docker Compose](https://docs.docker.com/compose/)
- [Go Docker Client](https://pkg.go.dev/github.com/docker/docker/client)
- [Local LLM Models](https://huggingface.co/models)