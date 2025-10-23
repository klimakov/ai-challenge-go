# Технологии для Day 3

## Основные технологии

### Go 1.25+
- **Последняя стабильная версия** - используем новейшие возможности
- **Улучшенная производительность** - оптимизации компилятора
- **Новые стандартные библиотеки** - расширенная функциональность

### SQLite
- **Встроенная база данных** - легкая и быстрая
- **SQL поддержка** - стандартные SQL запросы
- **Файловая база** - простое развертывание
- **Производительность** - оптимизированная работа

### database/sql
- **Стандартная библиотека** - встроенная поддержка БД
- **Драйверы** - поддержка различных БД
- **Connection pooling** - пул соединений
- **Транзакции** - ACID поддержка

### encoding/json
- **JSON обработка** - сериализация/десериализация
- **Структуры** - маппинг на Go структуры
- **Теги** - управление полями
- **Производительность** - быстрая работа

### viper
- **Конфигурация** - управление настройками
- **Переменные окружения** - автоматическое связывание
- **YAML/JSON** - гибкие форматы
- **Валидация** - проверка данных

## Архитектурные решения

### Режим наставника
```go
type MentorMode struct {
    active      bool
    context     *ConversationContext
    adviceCache map[string]*Advice
    logger      *slog.Logger
}

type ConversationContext struct {
    UserID      string
    History     []Message
    Preferences map[string]interface{}
    LastAdvice  *Advice
}
```

### Структуры данных
```go
type Advice struct {
    ID          string    `json:"id"`
    Title       string    `json:"title"`
    Steps       []Step    `json:"steps"`
    Warnings    []string  `json:"warnings"`
    NextSteps   []string  `json:"nextSteps"`
    Personalized bool     `json:"personalized"`
    Difficulty  string    `json:"difficulty"`
    EstimatedTime string  `json:"estimatedTime"`
    CreatedAt   time.Time `json:"createdAt"`
}

type Step struct {
    Step        int    `json:"step"`
    Title       string `json:"title"`
    Description string `json:"description"`
    Duration    string `json:"duration"`
    Difficulty  string `json:"difficulty"`
}
```

### Репозитории
```go
type ConversationRepository interface {
    Save(conversation *Conversation) error
    GetByUserID(userID string) ([]*Conversation, error)
    GetByID(id string) (*Conversation, error)
    Delete(id string) error
}

type UserProfileRepository interface {
    Save(profile *UserProfile) error
    GetByUserID(userID string) (*UserProfile, error)
    Update(profile *UserProfile) error
}
```

### Сервисы
```go
type MentorService struct {
    contextRepo    ConversationRepository
    profileRepo    UserProfileRepository
    adviceCache    map[string]*Advice
    logger         *slog.Logger
}

func (s *MentorService) GenerateAdvice(request *MentorRequest) (*MentorResponse, error) {
    // Получение контекста пользователя
    context, err := s.getUserContext(request.UserID)
    if err != nil {
        return nil, err
    }
    
    // Генерация персонализированного совета
    advice := s.createPersonalizedAdvice(request, context)
    
    // Сохранение в кэш
    s.adviceCache[advice.ID] = advice
    
    return &MentorResponse{
        Advice: advice,
        Context: context,
    }, nil
}
```

## База данных

### Схема SQLite
```sql
CREATE TABLE conversations (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    message TEXT NOT NULL,
    response TEXT NOT NULL,
    mode TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE user_profiles (
    user_id TEXT PRIMARY KEY,
    preferences TEXT,
    difficulty_level TEXT DEFAULT 'beginner',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE advice_history (
    id TEXT PRIMARY KEY,
    user_id TEXT NOT NULL,
    advice_data TEXT NOT NULL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### Миграции
```go
func RunMigrations(db *sql.DB) error {
    migrations := []string{
        `CREATE TABLE IF NOT EXISTS conversations (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            message TEXT NOT NULL,
            response TEXT NOT NULL,
            mode TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )`,
        `CREATE TABLE IF NOT EXISTS user_profiles (
            user_id TEXT PRIMARY KEY,
            preferences TEXT,
            difficulty_level TEXT DEFAULT 'beginner',
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
            updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )`,
        `CREATE TABLE IF NOT EXISTS advice_history (
            id TEXT PRIMARY KEY,
            user_id TEXT NOT NULL,
            advice_data TEXT NOT NULL,
            created_at DATETIME DEFAULT CURRENT_TIMESTAMP
        )`,
    }
    
    for _, migration := range migrations {
        if _, err := db.Exec(migration); err != nil {
            return fmt.Errorf("failed to run migration: %w", err)
        }
    }
    
    return nil
}
```

## JSON генерация

### Шаблоны советов
```go
type AdviceTemplate struct {
    Title       string   `json:"title"`
    Steps       []string `json:"steps"`
    Warnings    []string `json:"warnings"`
    NextSteps   []string `json:"nextSteps"`
}

var adviceTemplates = map[string]AdviceTemplate{
    "programming": {
        Title: "Путь к мастерству кода",
        Steps: []string{
            "Выбери темный язык - Go или Rust",
            "Пиши код ночью, когда тьма сильна",
            "Изучай алгоритмы через призму силы",
        },
        Warnings: []string{
            "Слабость в коде ведет к падению",
        },
        NextSteps: []string{
            "Начни с простых проектов",
            "Изучай паттерны проектирования",
            "Практикуйся ежедневно",
        },
    },
    "strength": {
        Title: "Путь к темной стороне силы",
        Steps: []string{
            "Откажись от сдерживающего",
            "Познай свой гнев",
            "Используй страх как силу",
        },
        Warnings: []string{
            "Сила развращает слабых, но освобождает сильных",
        },
        NextSteps: []string{
            "Начни с медитации",
            "Найди опытного наставника",
            "Практикуй контроль эмоций",
        },
    },
}
```

### Генерация JSON
```go
func (s *MentorService) generateAdviceJSON(topic string, context *ConversationContext) (*Advice, error) {
    template, exists := adviceTemplates[topic]
    if !exists {
        return nil, fmt.Errorf("unknown topic: %s", topic)
    }
    
    advice := &Advice{
        ID:          generateID(),
        Title:       template.Title,
        Personalized: true,
        Difficulty:  context.GetDifficultyLevel(),
        CreatedAt:   time.Now(),
    }
    
    // Генерация шагов
    for i, stepDesc := range template.Steps {
        step := Step{
            Step:        i + 1,
            Title:       fmt.Sprintf("Шаг %d", i+1),
            Description: stepDesc,
            Duration:    s.estimateDuration(i + 1),
            Difficulty:  s.getStepDifficulty(i + 1),
        }
        advice.Steps = append(advice.Steps, step)
    }
    
    // Добавление предупреждений
    advice.Warnings = template.Warnings
    
    // Персонализация следующих шагов
    advice.NextSteps = s.personalizeNextSteps(template.NextSteps, context)
    
    return advice, nil
}
```

## Кэширование

### Простое кэширование
```go
type AdviceCache struct {
    cache map[string]*Advice
    mutex sync.RWMutex
    ttl   time.Duration
}

func NewAdviceCache(ttl time.Duration) *AdviceCache {
    return &AdviceCache{
        cache: make(map[string]*Advice),
        ttl:   ttl,
    }
}

func (c *AdviceCache) Get(key string) (*Advice, bool) {
    c.mutex.RLock()
    defer c.mutex.RUnlock()
    
    advice, exists := c.cache[key]
    if !exists {
        return nil, false
    }
    
    // Проверка TTL
    if time.Since(advice.CreatedAt) > c.ttl {
        delete(c.cache, key)
        return nil, false
    }
    
    return advice, true
}

func (c *AdviceCache) Set(key string, advice *Advice) {
    c.mutex.Lock()
    defer c.mutex.Unlock()
    
    c.cache[key] = advice
}
```

## Экспорт данных

### Экспорт в JSON
```go
func (s *MentorService) ExportAdvice(userID string, format string) (string, error) {
    advice, err := s.getUserAdvice(userID)
    if err != nil {
        return "", err
    }
    
    switch format {
    case "json":
        return s.exportToJSON(advice)
    case "markdown":
        return s.exportToMarkdown(advice)
    default:
        return "", fmt.Errorf("unsupported format: %s", format)
    }
}

func (s *MentorService) exportToJSON(advice []*Advice) (string, error) {
    data := map[string]interface{}{
        "exported_at": time.Now(),
        "advice":      advice,
        "total_count": len(advice),
    }
    
    jsonData, err := json.MarshalIndent(data, "", "  ")
    if err != nil {
        return "", err
    }
    
    return string(jsonData), nil
}
```

## Тестирование

### Unit тесты
```go
func TestMentorService(t *testing.T) {
    // Настройка mock репозиториев
    mockContextRepo := &MockConversationRepository{}
    mockProfileRepo := &MockUserProfileRepository{}
    
    service := &MentorService{
        contextRepo: mockContextRepo,
        profileRepo: mockProfileRepo,
        adviceCache: make(map[string]*Advice),
        logger:      slog.Default(),
    }
    
    // Тест генерации совета
    request := &MentorRequest{
        UserID: "test-user",
        Topic:  "programming",
        Query:  "Как стать программистом?",
    }
    
    response, err := service.GenerateAdvice(request)
    assert.NoError(t, err)
    assert.NotNil(t, response)
    assert.True(t, response.Advice.Personalized)
    assert.Equal(t, "programming", response.Advice.Title)
}
```

### Интеграционные тесты
```go
func TestMentorServiceIntegration(t *testing.T) {
    // Настройка тестовой БД
    db, err := sql.Open("sqlite3", ":memory:")
    assert.NoError(t, err)
    defer db.Close()
    
    // Запуск миграций
    err = RunMigrations(db)
    assert.NoError(t, err)
    
    // Создание репозиториев
    contextRepo := NewConversationRepository(db)
    profileRepo := NewUserProfileRepository(db)
    
    service := &MentorService{
        contextRepo: contextRepo,
        profileRepo: profileRepo,
        adviceCache: make(map[string]*Advice),
        logger:      slog.Default(),
    }
    
    // Тест полного цикла
    request := &MentorRequest{
        UserID: "test-user",
        Topic:  "strength",
        Query:  "Как развить силу?",
    }
    
    response, err := service.GenerateAdvice(request)
    assert.NoError(t, err)
    assert.NotNil(t, response)
    
    // Проверка сохранения в БД
    conversations, err := contextRepo.GetByUserID("test-user")
    assert.NoError(t, err)
    assert.Len(t, conversations, 1)
}
```