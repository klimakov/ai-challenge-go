# Технологии для Day 4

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

### math/stat
- **Статистика** - встроенные статистические функции
- **Метрики** - расчет средних, медиан, стандартных отклонений
- **Анализ** - корреляция, регрессия
- **Производительность** - оптимизированные алгоритмы

## Архитектурные решения

### Параметры модели
```go
type ModelParameters struct {
    Temperature float64 `json:"temperature"`
    TopP        float64 `json:"top_p"`
    MaxTokens   int     `json:"max_tokens"`
    FrequencyPenalty float64 `json:"frequency_penalty,omitempty"`
    PresencePenalty  float64 `json:"presence_penalty,omitempty"`
}

type ParameterRange struct {
    Min float64 `json:"min"`
    Max float64 `json:"max"`
    Step float64 `json:"step"`
}

var ParameterRanges = map[string]ParameterRange{
    "temperature": {Min: 0.1, Max: 2.0, Step: 0.1},
    "top_p":       {Min: 0.1, Max: 1.0, Step: 0.05},
    "max_tokens":  {Min: 50, Max: 2000, Step: 50},
}
```

### Эксперименты
```go
type Experiment struct {
    ID          string          `json:"id"`
    Name        string          `json:"name"`
    Parameters  ModelParameters `json:"parameters"`
    Question    string          `json:"question"`
    Results     []ExperimentResult `json:"results"`
    CreatedAt   time.Time       `json:"created_at"`
    Status      string          `json:"status"`
}

type ExperimentResult struct {
    ID              string    `json:"id"`
    Response        string    `json:"response"`
    QualityScore    float64   `json:"quality_score"`
    CreativityScore float64   `json:"creativity_score"`
    ResponseTime    float64   `json:"response_time"`
    TokensGenerated int       `json:"tokens_generated"`
    CreatedAt       time.Time `json:"created_at"`
}
```

### Метрики
```go
type Metrics struct {
    QualityScore    float64 `json:"quality_score"`
    CreativityScore float64 `json:"creativity_score"`
    ResponseTime    float64 `json:"response_time"`
    TokensGenerated int     `json:"tokens_generated"`
    SuccessRate     float64 `json:"success_rate"`
    ErrorRate       float64 `json:"error_rate"`
}

type ExperimentMetrics struct {
    ExperimentID    string    `json:"experiment_id"`
    TotalTests      int       `json:"total_tests"`
    AverageQuality  float64   `json:"average_quality"`
    AverageCreativity float64 `json:"average_creativity"`
    AverageTime     float64   `json:"average_time"`
    BestResult      *ExperimentResult `json:"best_result"`
    WorstResult     *ExperimentResult `json:"worst_result"`
}
```

## База данных

### Схема SQLite
```sql
CREATE TABLE experiments (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    parameters TEXT NOT NULL,
    question TEXT NOT NULL,
    status TEXT DEFAULT 'running',
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME
);

CREATE TABLE experiment_results (
    id TEXT PRIMARY KEY,
    experiment_id TEXT NOT NULL,
    response TEXT NOT NULL,
    quality_score REAL,
    creativity_score REAL,
    response_time REAL,
    tokens_generated INTEGER,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (experiment_id) REFERENCES experiments (id)
);

CREATE TABLE parameter_configs (
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    temperature REAL,
    top_p REAL,
    max_tokens INTEGER,
    frequency_penalty REAL,
    presence_penalty REAL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### Репозитории
```go
type ExperimentRepository interface {
    Save(experiment *Experiment) error
    GetByID(id string) (*Experiment, error)
    GetAll() ([]*Experiment, error)
    Update(experiment *Experiment) error
    Delete(id string) error
}

type ExperimentResultRepository interface {
    Save(result *ExperimentResult) error
    GetByExperimentID(experimentID string) ([]*ExperimentResult, error)
    GetByID(id string) (*ExperimentResult, error)
    Delete(id string) error
}
```

## A/B тестирование

### Конфигурация тестов
```go
type ABTestConfig struct {
    Name        string            `json:"name"`
    Variants    []ModelParameters `json:"variants"`
    SampleSize  int               `json:"sample_size"`
    Duration    time.Duration     `json:"duration"`
    Metrics     []string          `json:"metrics"`
}

type ABTestResult struct {
    ConfigID    string                    `json:"config_id"`
    Variants    []VariantResult           `json:"variants"`
    Winner      string                    `json:"winner"`
    Confidence  float64                   `json:"confidence"`
    CompletedAt time.Time                 `json:"completed_at"`
}

type VariantResult struct {
    Parameters    ModelParameters `json:"parameters"`
    SampleSize    int             `json:"sample_size"`
    AverageScore  float64         `json:"average_score"`
    StdDev        float64         `json:"std_dev"`
    PValue        float64         `json:"p_value"`
}
```

### Статистический анализ
```go
func (s *ExperimentService) analyzeABTest(config *ABTestConfig) (*ABTestResult, error) {
    results := make([]VariantResult, len(config.Variants))
    
    for i, variant := range config.Variants {
        // Получение результатов для варианта
        variantResults, err := s.getVariantResults(config.Name, variant)
        if err != nil {
            return nil, err
        }
        
        // Расчет статистики
        scores := make([]float64, len(variantResults))
        for j, result := range variantResults {
            scores[j] = result.QualityScore
        }
        
        avgScore := stat.Mean(scores, nil)
        stdDev := stat.StdDev(scores, nil)
        
        results[i] = VariantResult{
            Parameters:   variant,
            SampleSize:   len(variantResults),
            AverageScore: avgScore,
            StdDev:       stdDev,
        }
    }
    
    // Определение победителя
    winner := s.determineWinner(results)
    confidence := s.calculateConfidence(results)
    
    return &ABTestResult{
        ConfigID:    config.Name,
        Variants:    results,
        Winner:      winner,
        Confidence:  confidence,
        CompletedAt: time.Now(),
    }, nil
}
```

## Метрики и анализ

### Расчет метрик
```go
func (s *ExperimentService) calculateMetrics(results []*ExperimentResult) *Metrics {
    if len(results) == 0 {
        return &Metrics{}
    }
    
    qualityScores := make([]float64, len(results))
    creativityScores := make([]float64, len(results))
    responseTimes := make([]float64, len(results))
    
    for i, result := range results {
        qualityScores[i] = result.QualityScore
        creativityScores[i] = result.CreativityScore
        responseTimes[i] = result.ResponseTime
    }
    
    return &Metrics{
        QualityScore:    stat.Mean(qualityScores, nil),
        CreativityScore: stat.Mean(creativityScores, nil),
        ResponseTime:    stat.Mean(responseTimes, nil),
        TokensGenerated: s.calculateAverageTokens(results),
        SuccessRate:     s.calculateSuccessRate(results),
        ErrorRate:       1.0 - s.calculateSuccessRate(results),
    }
}
```

### Корреляционный анализ
```go
func (s *ExperimentService) analyzeCorrelations(experiments []*Experiment) map[string]float64 {
    correlations := make(map[string]float64)
    
    // Сбор данных
    temperatures := make([]float64, 0)
    qualityScores := make([]float64, 0)
    creativityScores := make([]float64, 0)
    responseTimes := make([]float64, 0)
    
    for _, exp := range experiments {
        for _, result := range exp.Results {
            temperatures = append(temperatures, exp.Parameters.Temperature)
            qualityScores = append(qualityScores, result.QualityScore)
            creativityScores = append(creativityScores, result.CreativityScore)
            responseTimes = append(responseTimes, result.ResponseTime)
        }
    }
    
    // Расчет корреляций
    correlations["temperature_quality"] = stat.Correlation(temperatures, qualityScores, nil)
    correlations["temperature_creativity"] = stat.Correlation(temperatures, creativityScores, nil)
    correlations["temperature_time"] = stat.Correlation(temperatures, responseTimes, nil)
    correlations["quality_creativity"] = stat.Correlation(qualityScores, creativityScores, nil)
    
    return correlations
}
```

## Экспорт результатов

### Генерация отчетов
```go
func (s *ExperimentService) GenerateReport(experimentID string) (string, error) {
    experiment, err := s.experimentRepo.GetByID(experimentID)
    if err != nil {
        return "", err
    }
    
    results, err := s.resultRepo.GetByExperimentID(experimentID)
    if err != nil {
        return "", err
    }
    
    metrics := s.calculateMetrics(results)
    
    report := &ExperimentReport{
        Experiment: experiment,
        Results:    results,
        Metrics:    metrics,
        GeneratedAt: time.Now(),
    }
    
    return s.formatReport(report)
}

func (s *ExperimentService) formatReport(report *ExperimentReport) (string, error) {
    template := `
# Эксперимент: {{.Experiment.Name}}

## Параметры
- Температура: {{.Experiment.Parameters.Temperature}}
- Top P: {{.Experiment.Parameters.TopP}}
- Max Tokens: {{.Experiment.Parameters.MaxTokens}}

## Результаты
- Всего тестов: {{len .Results}}
- Средняя оценка качества: {{printf "%.2f" .Metrics.QualityScore}}
- Средняя оценка креативности: {{printf "%.2f" .Metrics.CreativityScore}}
- Среднее время ответа: {{printf "%.2f" .Metrics.ResponseTime}}с

## Детальные результаты
{{range .Results}}
- ID: {{.ID}}
- Качество: {{printf "%.2f" .QualityScore}}
- Креативность: {{printf "%.2f" .CreativityScore}}
- Время: {{printf "%.2f" .ResponseTime}}с
{{end}}
`
    
    tmpl, err := template.New("report").Parse(template)
    if err != nil {
        return "", err
    }
    
    var buf bytes.Buffer
    if err := tmpl.Execute(&buf, report); err != nil {
        return "", err
    }
    
    return buf.String(), nil
}
```

## Тестирование

### Unit тесты
```go
func TestExperimentService(t *testing.T) {
    // Настройка mock репозиториев
    mockExperimentRepo := &MockExperimentRepository{}
    mockResultRepo := &MockExperimentResultRepository{}
    
    service := &ExperimentService{
        experimentRepo: mockExperimentRepo,
        resultRepo:     mockResultRepo,
        logger:         slog.Default(),
    }
    
    // Тест создания эксперимента
    params := ModelParameters{
        Temperature: 0.7,
        TopP:        0.9,
        MaxTokens:   150,
    }
    
    experiment, err := service.CreateExperiment("test", params, "Что такое сила?")
    assert.NoError(t, err)
    assert.NotNil(t, experiment)
    assert.Equal(t, "test", experiment.Name)
    assert.Equal(t, params, experiment.Parameters)
}
```

### Интеграционные тесты
```go
func TestExperimentServiceIntegration(t *testing.T) {
    // Настройка тестовой БД
    db, err := sql.Open("sqlite3", ":memory:")
    assert.NoError(t, err)
    defer db.Close()
    
    // Запуск миграций
    err = RunMigrations(db)
    assert.NoError(t, err)
    
    // Создание сервиса
    service := NewExperimentService(db, slog.Default())
    
    // Тест полного цикла эксперимента
    params := ModelParameters{
        Temperature: 0.7,
        TopP:        0.9,
        MaxTokens:   150,
    }
    
    experiment, err := service.CreateExperiment("integration_test", params, "Тестовый вопрос")
    assert.NoError(t, err)
    
    // Запуск эксперимента
    err = service.RunExperiment(experiment.ID)
    assert.NoError(t, err)
    
    // Проверка результатов
    results, err := service.GetResults(experiment.ID)
    assert.NoError(t, err)
    assert.NotEmpty(t, results)
}
```