# Технологии для Day 6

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

### html/template
- **HTML шаблоны** - генерация HTML отчетов
- **Динамический контент** - вставка данных
- **Условная логика** - условное отображение
- **Циклы** - повторяющиеся элементы

### encoding/json
- **JSON обработка** - сериализация/десериализация
- **Структуры** - маппинг на Go структуры
- **Теги** - управление полями
- **Производительность** - быстрая работа

## Архитектурные решения

### Тестирование моделей
```go
type ModelTest struct {
    ID          string    `json:"id"`
    ModelName   string    `json:"model_name"`
    TestSuite   string    `json:"test_suite"`
    Status      string    `json:"status"`
    StartedAt   time.Time `json:"started_at"`
    CompletedAt time.Time `json:"completed_at"`
    Results     []TestResult `json:"results"`
}

type TestResult struct {
    ID              string    `json:"id"`
    TestCase        string    `json:"test_case"`
    Input           string    `json:"input"`
    ExpectedOutput  string    `json:"expected_output"`
    ActualOutput    string    `json:"actual_output"`
    QualityScore    float64   `json:"quality_score"`
    CreativityScore float64   `json:"creativity_score"`
    AccuracyScore   float64   `json:"accuracy_score"`
    ResponseTime    float64   `json:"response_time"`
    TokensGenerated int       `json:"tokens_generated"`
    Status          string    `json:"status"`
    Error           string    `json:"error,omitempty"`
    CreatedAt       time.Time `json:"created_at"`
}
```

### Тестовые случаи
```go
type TestCase struct {
    ID           string   `json:"id"`
    Category     string   `json:"category"`
    Input        string   `json:"input"`
    ExpectedTags []string `json:"expected_tags"`
    Difficulty   string   `json:"difficulty"`
    Weight       float64  `json:"weight"`
}

type TestSuite struct {
    ID          string     `json:"id"`
    Name        string     `json:"name"`
    Description string     `json:"description"`
    TestCases   []TestCase `json:"test_cases"`
    CreatedAt   time.Time  `json:"created_at"`
}

var DefaultTestSuites = map[string]TestSuite{
    "basic": {
        ID:   "basic",
        Name: "Базовые тесты",
        Description: "Основные тесты функциональности",
        TestCases: []TestCase{
            {
                ID:           "greeting",
                Category:     "greeting",
                Input:        "Привет!",
                ExpectedTags: []string{"greeting", "friendly"},
                Difficulty:   "easy",
                Weight:       1.0,
            },
            {
                ID:           "question",
                Category:     "question",
                Input:        "Что такое сила?",
                ExpectedTags: []string{"question", "philosophy"},
                Difficulty:   "medium",
                Weight:       1.5,
            },
        },
    },
    "advanced": {
        ID:   "advanced",
        Name: "Продвинутые тесты",
        Description: "Сложные тесты для проверки качества",
        TestCases: []TestCase{
            {
                ID:           "complex_question",
                Category:     "complex",
                Input:        "Объясни разницу между светлой и темной стороной силы",
                ExpectedTags: []string{"explanation", "philosophy", "detailed"},
                Difficulty:   "hard",
                Weight:       2.0,
            },
        },
    },
}
```

### Метрики и анализ
```go
type ModelMetrics struct {
    ModelName        string    `json:"model_name"`
    TotalTests       int       `json:"total_tests"`
    SuccessRate      float64   `json:"success_rate"`
    AverageQuality   float64   `json:"average_quality"`
    AverageCreativity float64  `json:"average_creativity"`
    AverageAccuracy  float64   `json:"average_accuracy"`
    AverageTime      float64   `json:"average_time"`
    BestResult       *TestResult `json:"best_result"`
    WorstResult      *TestResult `json:"worst_result"`
    CreatedAt        time.Time `json:"created_at"`
}

type ComparisonResult struct {
    Models           []string              `json:"models"`
    Performance      PerformanceComparison `json:"performance"`
    Quality          QualityComparison     `json:"quality"`
    Recommendations  []string              `json:"recommendations"`
    CostAnalysis     CostAnalysis          `json:"cost_analysis"`
}

type PerformanceComparison struct {
    Fastest    ModelScore `json:"fastest"`
    MostAccurate ModelScore `json:"most_accurate"`
    MostCreative ModelScore `json:"most_creative"`
}

type ModelScore struct {
    Model    string  `json:"model"`
    Score    float64 `json:"score"`
    Advantage string `json:"advantage"`
}
```

## База данных

### Схема SQLite
```sql
CREATE TABLE model_tests (
    id TEXT PRIMARY KEY,
    model_name TEXT NOT NULL,
    test_suite TEXT NOT NULL,
    status TEXT DEFAULT 'running',
    started_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    completed_at DATETIME
);

CREATE TABLE test_results (
    id TEXT PRIMARY KEY,
    test_id TEXT NOT NULL,
    test_case TEXT NOT NULL,
    input TEXT NOT NULL,
    expected_output TEXT,
    actual_output TEXT NOT NULL,
    quality_score REAL,
    creativity_score REAL,
    accuracy_score REAL,
    response_time REAL,
    tokens_generated INTEGER,
    status TEXT NOT NULL,
    error TEXT,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (test_id) REFERENCES model_tests (id)
);

CREATE TABLE model_metrics (
    id TEXT PRIMARY KEY,
    model_name TEXT NOT NULL,
    total_tests INTEGER,
    success_rate REAL,
    average_quality REAL,
    average_creativity REAL,
    average_accuracy REAL,
    average_time REAL,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

### Репозитории
```go
type ModelTestRepository interface {
    Save(test *ModelTest) error
    GetByID(id string) (*ModelTest, error)
    GetAll() ([]*ModelTest, error)
    Update(test *ModelTest) error
    Delete(id string) error
}

type TestResultRepository interface {
    Save(result *TestResult) error
    GetByTestID(testID string) ([]*TestResult, error)
    GetByModelName(modelName string) ([]*TestResult, error)
    GetByID(id string) (*TestResult, error)
    Delete(id string) error
}

type ModelMetricsRepository interface {
    Save(metrics *ModelMetrics) error
    GetByModelName(modelName string) (*ModelMetrics, error)
    GetAll() ([]*ModelMetrics, error)
    Update(metrics *ModelMetrics) error
}
```

## Генерация отчетов

### HTML шаблоны
```go
const ReportTemplate = `
<!DOCTYPE html>
<html>
<head>
    <title>Отчет тестирования моделей</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .header { background: #f0f0f0; padding: 20px; border-radius: 5px; }
        .section { margin: 20px 0; }
        .table { width: 100%; border-collapse: collapse; }
        .table th, .table td { border: 1px solid #ddd; padding: 8px; text-align: left; }
        .table th { background-color: #f2f2f2; }
        .metric { display: inline-block; margin: 10px; padding: 10px; background: #e9e9e9; border-radius: 5px; }
        .chart { width: 100%; height: 300px; }
    </style>
</head>
<body>
    <div class="header">
        <h1>Отчет тестирования моделей</h1>
        <p>Сгенерирован: {{.GeneratedAt.Format "2006-01-02 15:04:05"}}</p>
    </div>
    
    <div class="section">
        <h2>Общая статистика</h2>
        <div class="metric">Всего тестов: {{.TotalTests}}</div>
        <div class="metric">Моделей: {{.ModelCount}}</div>
        <div class="metric">Успешных: {{.SuccessCount}}</div>
        <div class="metric">Неудачных: {{.FailureCount}}</div>
    </div>
    
    <div class="section">
        <h2>Результаты по моделям</h2>
        <table class="table">
            <thead>
                <tr>
                    <th>Модель</th>
                    <th>Тестов</th>
                    <th>Успешность</th>
                    <th>Качество</th>
                    <th>Креативность</th>
                    <th>Точность</th>
                    <th>Время</th>
                </tr>
            </thead>
            <tbody>
                {{range .ModelMetrics}}
                <tr>
                    <td>{{.ModelName}}</td>
                    <td>{{.TotalTests}}</td>
                    <td>{{printf "%.1f%%" .SuccessRate}}</td>
                    <td>{{printf "%.2f" .AverageQuality}}</td>
                    <td>{{printf "%.2f" .AverageCreativity}}</td>
                    <td>{{printf "%.2f" .AverageAccuracy}}</td>
                    <td>{{printf "%.2fs" .AverageTime}}</td>
                </tr>
                {{end}}
            </tbody>
        </table>
    </div>
    
    <div class="section">
        <h2>Рекомендации</h2>
        <ul>
            {{range .Recommendations}}
            <li>{{.}}</li>
            {{end}}
        </ul>
    </div>
</body>
</html>
`
```

### Генерация отчетов
```go
func (s *TestService) GenerateReport(testID string) (string, error) {
    test, err := s.testRepo.GetByID(testID)
    if err != nil {
        return "", err
    }
    
    results, err := s.resultRepo.GetByTestID(testID)
    if err != nil {
        return "", err
    }
    
    metrics := s.calculateMetrics(results)
    
    report := &TestReport{
        Test:         test,
        Results:      results,
        ModelMetrics: metrics,
        GeneratedAt:  time.Now(),
        TotalTests:   len(results),
        ModelCount:   1,
        SuccessCount: s.countSuccess(results),
        FailureCount: s.countFailures(results),
    }
    
    return s.generateHTMLReport(report)
}

func (s *TestService) generateHTMLReport(report *TestReport) (string, error) {
    tmpl, err := template.New("report").Parse(ReportTemplate)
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

## Сравнение моделей

### Анализ производительности
```go
func (s *TestService) CompareModels(modelNames []string) (*ComparisonResult, error) {
    var allMetrics []*ModelMetrics
    
    for _, modelName := range modelNames {
        metrics, err := s.metricsRepo.GetByModelName(modelName)
        if err != nil {
            return nil, err
        }
        allMetrics = append(allMetrics, metrics)
    }
    
    if len(allMetrics) == 0 {
        return nil, fmt.Errorf("no metrics found for models")
    }
    
    // Анализ производительности
    performance := s.analyzePerformance(allMetrics)
    
    // Анализ качества
    quality := s.analyzeQuality(allMetrics)
    
    // Генерация рекомендаций
    recommendations := s.generateRecommendations(allMetrics)
    
    // Анализ стоимости
    costAnalysis := s.analyzeCosts(modelNames)
    
    return &ComparisonResult{
        Models:          modelNames,
        Performance:     performance,
        Quality:         quality,
        Recommendations: recommendations,
        CostAnalysis:    costAnalysis,
    }, nil
}

func (s *TestService) analyzePerformance(metrics []*ModelMetrics) PerformanceComparison {
    var fastest, mostAccurate, mostCreative ModelScore
    
    for _, m := range metrics {
        // Самый быстрый
        if fastest.Score == 0 || m.AverageTime < fastest.Score {
            fastest = ModelScore{
                Model: m.ModelName,
                Score: m.AverageTime,
                Advantage: fmt.Sprintf("%.1f%% быстрее", s.calculateAdvantage(m.AverageTime, metrics)),
            }
        }
        
        // Самый точный
        if m.AverageAccuracy > mostAccurate.Score {
            mostAccurate = ModelScore{
                Model: m.ModelName,
                Score: m.AverageAccuracy,
                Advantage: fmt.Sprintf("%.1f%% точнее", s.calculateAccuracyAdvantage(m.AverageAccuracy, metrics)),
            }
        }
        
        // Самый креативный
        if m.AverageCreativity > mostCreative.Score {
            mostCreative = ModelScore{
                Model: m.ModelName,
                Score: m.AverageCreativity,
                Advantage: fmt.Sprintf("%.1f%% креативнее", s.calculateCreativityAdvantage(m.AverageCreativity, metrics)),
            }
        }
    }
    
    return PerformanceComparison{
        Fastest:       fastest,
        MostAccurate:  mostAccurate,
        MostCreative:  mostCreative,
    }
}
```

## Автоматическое тестирование

### Запуск тестов
```go
func (s *TestService) RunTests(modelName string, testSuite string) (*ModelTest, error) {
    // Создание теста
    test := &ModelTest{
        ID:        generateID(),
        ModelName: modelName,
        TestSuite: testSuite,
        Status:    "running",
        StartedAt: time.Now(),
    }
    
    if err := s.testRepo.Save(test); err != nil {
        return nil, err
    }
    
    // Получение тестовых случаев
    suite, exists := DefaultTestSuites[testSuite]
    if !exists {
        return nil, fmt.Errorf("test suite %s not found", testSuite)
    }
    
    // Запуск тестов
    go s.runTestCases(test, suite.TestCases)
    
    return test, nil
}

func (s *TestService) runTestCases(test *ModelTest, testCases []TestCase) {
    for _, testCase := range testCases {
        result := s.runTestCase(test, testCase)
        if err := s.resultRepo.Save(result); err != nil {
            s.logger.Error("failed to save test result", "error", err)
        }
    }
    
    // Завершение теста
    test.Status = "completed"
    test.CompletedAt = time.Now()
    s.testRepo.Update(test)
    
    // Расчет метрик
    s.calculateAndSaveMetrics(test)
}
```

## Тестирование

### Unit тесты
```go
func TestTestService(t *testing.T) {
    // Настройка mock репозиториев
    mockTestRepo := &MockModelTestRepository{}
    mockResultRepo := &MockTestResultRepository{}
    mockMetricsRepo := &MockModelMetricsRepository{}
    
    service := &TestService{
        testRepo:     mockTestRepo,
        resultRepo:   mockResultRepo,
        metricsRepo:  mockMetricsRepo,
        logger:       slog.Default(),
    }
    
    // Тест запуска тестов
    test, err := service.RunTests("test-model", "basic")
    assert.NoError(t, err)
    assert.NotNil(t, test)
    assert.Equal(t, "test-model", test.ModelName)
    assert.Equal(t, "basic", test.TestSuite)
    assert.Equal(t, "running", test.Status)
}
```

### Интеграционные тесты
```go
func TestTestServiceIntegration(t *testing.T) {
    // Настройка тестовой БД
    db, err := sql.Open("sqlite3", ":memory:")
    assert.NoError(t, err)
    defer db.Close()
    
    // Запуск миграций
    err = RunMigrations(db)
    assert.NoError(t, err)
    
    // Создание сервиса
    service := NewTestService(db, slog.Default())
    
    // Тест полного цикла тестирования
    test, err := service.RunTests("integration-test", "basic")
    assert.NoError(t, err)
    
    // Ожидание завершения тестов
    time.Sleep(2 * time.Second)
    
    // Проверка результатов
    results, err := service.GetResults(test.ID)
    assert.NoError(t, err)
    assert.NotEmpty(t, results)
    
    // Проверка метрик
    metrics, err := service.GetMetrics("integration-test")
    assert.NoError(t, err)
    assert.NotNil(t, metrics)
}
```