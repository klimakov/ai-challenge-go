# Обучение для Day 3

## SQLite в Go

### Установка драйвера
```bash
go get github.com/mattn/go-sqlite3
```

### Подключение к базе данных
```go
import (
    "database/sql"
    _ "github.com/mattn/go-sqlite3"
)

func main() {
    db, err := sql.Open("sqlite3", "./chat.db")
    if err != nil {
        log.Fatal(err)
    }
    defer db.Close()
    
    // Проверка подключения
    if err := db.Ping(); err != nil {
        log.Fatal(err)
    }
    
    fmt.Println("Подключение к базе данных успешно!")
}
```

### Создание таблиц
```go
func createTables(db *sql.DB) error {
    queries := []string{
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
    
    for _, query := range queries {
        if _, err := db.Exec(query); err != nil {
            return fmt.Errorf("ошибка создания таблицы: %w", err)
        }
    }
    
    return nil
}
```

### Вставка данных
```go
func insertConversation(db *sql.DB, conv *Conversation) error {
    query := `INSERT INTO conversations (id, user_id, message, response, mode) 
              VALUES (?, ?, ?, ?, ?)`
    
    _, err := db.Exec(query, conv.ID, conv.UserID, conv.Message, conv.Response, conv.Mode)
    if err != nil {
        return fmt.Errorf("ошибка вставки разговора: %w", err)
    }
    
    return nil
}
```

### Выборка данных
```go
func getConversationsByUser(db *sql.DB, userID string) ([]*Conversation, error) {
    query := `SELECT id, user_id, message, response, mode, created_at 
              FROM conversations WHERE user_id = ? ORDER BY created_at DESC`
    
    rows, err := db.Query(query, userID)
    if err != nil {
        return nil, fmt.Errorf("ошибка запроса: %w", err)
    }
    defer rows.Close()
    
    var conversations []*Conversation
    for rows.Next() {
        var conv Conversation
        err := rows.Scan(&conv.ID, &conv.UserID, &conv.Message, 
                        &conv.Response, &conv.Mode, &conv.CreatedAt)
        if err != nil {
            return nil, fmt.Errorf("ошибка сканирования: %w", err)
        }
        conversations = append(conversations, &conv)
    }
    
    return conversations, nil
}
```

## Репозитории

### Базовый интерфейс репозитория
```go
type Repository interface {
    Save(entity interface{}) error
    GetByID(id string) (interface{}, error)
    GetAll() ([]interface{}, error)
    Update(entity interface{}) error
    Delete(id string) error
}
```

### Реализация репозитория
```go
type ConversationRepository struct {
    db *sql.DB
}

func NewConversationRepository(db *sql.DB) *ConversationRepository {
    return &ConversationRepository{db: db}
}

func (r *ConversationRepository) Save(conversation *Conversation) error {
    query := `INSERT INTO conversations (id, user_id, message, response, mode) 
              VALUES (?, ?, ?, ?, ?)`
    
    _, err := r.db.Exec(query, conversation.ID, conversation.UserID, 
                       conversation.Message, conversation.Response, conversation.Mode)
    return err
}

func (r *ConversationRepository) GetByID(id string) (*Conversation, error) {
    query := `SELECT id, user_id, message, response, mode, created_at 
              FROM conversations WHERE id = ?`
    
    var conv Conversation
    err := r.db.QueryRow(query, id).Scan(
        &conv.ID, &conv.UserID, &conv.Message, 
        &conv.Response, &conv.Mode, &conv.CreatedAt,
    )
    
    if err != nil {
        if err == sql.ErrNoRows {
            return nil, fmt.Errorf("разговор не найден")
        }
        return nil, err
    }
    
    return &conv, nil
}
```

## Сервисы

### Базовый сервис
```go
type Service interface {
    ProcessRequest(request interface{}) (interface{}, error)
    ValidateInput(input interface{}) error
    LogActivity(activity string, data interface{}) error
}
```

### Реализация сервиса
```go
type MentorService struct {
    contextRepo    ConversationRepository
    profileRepo    UserProfileRepository
    adviceCache    map[string]*Advice
    logger         *slog.Logger
}

func NewMentorService(contextRepo ConversationRepository, 
                     profileRepo UserProfileRepository, 
                     logger *slog.Logger) *MentorService {
    return &MentorService{
        contextRepo: contextRepo,
        profileRepo: profileRepo,
        adviceCache: make(map[string]*Advice),
        logger:      logger,
    }
}

func (s *MentorService) GenerateAdvice(request *MentorRequest) (*MentorResponse, error) {
    // Валидация входных данных
    if err := s.validateRequest(request); err != nil {
        return nil, err
    }
    
    // Получение контекста пользователя
    context, err := s.getUserContext(request.UserID)
    if err != nil {
        return nil, err
    }
    
    // Генерация персонализированного совета
    advice := s.createPersonalizedAdvice(request, context)
    
    // Сохранение в кэш
    s.adviceCache[advice.ID] = advice
    
    // Логирование
    s.logger.Info("сгенерирован совет", "user_id", request.UserID, "advice_id", advice.ID)
    
    return &MentorResponse{
        Advice: advice,
        Context: context,
    }, nil
}
```

## JSON генерация

### Создание JSON структур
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

### Генерация JSON
```go
func (s *MentorService) generateAdviceJSON(topic string, context *ConversationContext) (*Advice, error) {
    template, exists := adviceTemplates[topic]
    if !exists {
        return nil, fmt.Errorf("неизвестная тема: %s", topic)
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

### Шаблоны советов
```go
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

### Очистка кэша
```go
func (c *AdviceCache) Cleanup() {
    c.mutex.Lock()
    defer c.mutex.Unlock()
    
    now := time.Now()
    for key, advice := range c.cache {
        if now.Sub(advice.CreatedAt) > c.ttl {
            delete(c.cache, key)
        }
    }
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
        return "", fmt.Errorf("неподдерживаемый формат: %s", format)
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

### Экспорт в Markdown
```go
func (s *MentorService) exportToMarkdown(advice []*Advice) (string, error) {
    var buf bytes.Buffer
    
    buf.WriteString("# Советы императора Палпатина\n\n")
    buf.WriteString(fmt.Sprintf("Экспортировано: %s\n\n", time.Now().Format("2006-01-02 15:04:05")))
    
    for i, a := range advice {
        buf.WriteString(fmt.Sprintf("## %d. %s\n\n", i+1, a.Title))
        
        if a.Personalized {
            buf.WriteString("**Персонализированный совет**\n\n")
        }
        
        buf.WriteString("### Шаги:\n\n")
        for _, step := range a.Steps {
            buf.WriteString(fmt.Sprintf("%d. **%s** - %s\n", step.Step, step.Title, step.Description))
            if step.Duration != "" {
                buf.WriteString(fmt.Sprintf("   - Время: %s\n", step.Duration))
            }
            if step.Difficulty != "" {
                buf.WriteString(fmt.Sprintf("   - Сложность: %s\n", step.Difficulty))
            }
            buf.WriteString("\n")
        }
        
        if len(a.Warnings) > 0 {
            buf.WriteString("### Предупреждения:\n\n")
            for _, warning := range a.Warnings {
                buf.WriteString(fmt.Sprintf("- %s\n", warning))
            }
            buf.WriteString("\n")
        }
        
        if len(a.NextSteps) > 0 {
            buf.WriteString("### Следующие шаги:\n\n")
            for _, nextStep := range a.NextSteps {
                buf.WriteString(fmt.Sprintf("- %s\n", nextStep))
            }
            buf.WriteString("\n")
        }
        
        buf.WriteString("---\n\n")
    }
    
    return buf.String(), nil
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
    err = createTables(db)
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

### Mock репозитории
```go
type MockConversationRepository struct {
    conversations map[string]*Conversation
    mutex         sync.RWMutex
}

func (m *MockConversationRepository) Save(conversation *Conversation) error {
    m.mutex.Lock()
    defer m.mutex.Unlock()
    
    m.conversations[conversation.ID] = conversation
    return nil
}

func (m *MockConversationRepository) GetByID(id string) (*Conversation, error) {
    m.mutex.RLock()
    defer m.mutex.RUnlock()
    
    conv, exists := m.conversations[id]
    if !exists {
        return nil, fmt.Errorf("разговор не найден")
    }
    
    return conv, nil
}
```

## Производительность

### Оптимизация запросов
```go
func (r *ConversationRepository) GetRecentConversations(userID string, limit int) ([]*Conversation, error) {
    query := `SELECT id, user_id, message, response, mode, created_at 
              FROM conversations 
              WHERE user_id = ? 
              ORDER BY created_at DESC 
              LIMIT ?`
    
    rows, err := r.db.Query(query, userID, limit)
    if err != nil {
        return nil, err
    }
    defer rows.Close()
    
    var conversations []*Conversation
    for rows.Next() {
        var conv Conversation
        err := rows.Scan(&conv.ID, &conv.UserID, &conv.Message, 
                        &conv.Response, &conv.Mode, &conv.CreatedAt)
        if err != nil {
            return nil, err
        }
        conversations = append(conversations, &conv)
    }
    
    return conversations, nil
}
```

### Индексы для производительности
```sql
CREATE INDEX idx_conversations_user_id ON conversations(user_id);
CREATE INDEX idx_conversations_created_at ON conversations(created_at);
CREATE INDEX idx_advice_history_user_id ON advice_history(user_id);
CREATE INDEX idx_advice_history_created_at ON advice_history(created_at);
```

## Безопасность

### Валидация входных данных
```go
func (s *MentorService) validateRequest(request *MentorRequest) error {
    if request.UserID == "" {
        return fmt.Errorf("user_id не может быть пустым")
    }
    
    if request.Topic == "" {
        return fmt.Errorf("topic не может быть пустым")
    }
    
    if request.Query == "" {
        return fmt.Errorf("query не может быть пустым")
    }
    
    if len(request.Query) > 1000 {
        return fmt.Errorf("query слишком длинный")
    }
    
    return nil
}
```

### SQL инъекции
```go
func (r *ConversationRepository) GetByUserIDAndMode(userID, mode string) ([]*Conversation, error) {
    // Использование параметризованных запросов
    query := `SELECT id, user_id, message, response, mode, created_at 
              FROM conversations 
              WHERE user_id = ? AND mode = ? 
              ORDER BY created_at DESC`
    
    rows, err := r.db.Query(query, userID, mode)
    if err != nil {
        return nil, err
    }
    defer rows.Close()
    
    // ... обработка результатов
}
```