# Обучение для Day 6

## HTML шаблоны в Go

### Создание HTML шаблонов
```go
import "html/template"

const TestReportTemplate = `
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

### Генерация HTML отчетов
```go
func generateHTMLReport(report *TestReport) (string, error) {
    tmpl, err := template.New("report").Parse(TestReportTemplate)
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

### Сохранение отчета в файл
```go
func saveReportToFile(report string, filename string) error {
    file, err := os.Create(filename)
    if err != nil {
        return err
    }
    defer file.Close()
    
    _, err = file.WriteString(report)
    if err != nil {
        return err
    }
    
    return nil
}
```

## Тестирование моделей

### Создание тестовых случаев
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

### Выполнение тестов
```go
func (s *TestService) runTestCase(test *ModelTest, testCase TestCase) *TestResult {
    startTime := time.Now()
    
    // Получение ответа от модели
    response, err := s.getModelResponse(test.ModelName, testCase.Input)
    
    responseTime := time.Since(startTime).Seconds()
    
    result := &TestResult{
        ID:              generateID(),
        TestCase:        testCase.ID,
        Input:           testCase.Input,
        ExpectedOutput:  testCase.ExpectedOutput,
        ActualOutput:    response,
        ResponseTime:    responseTime,
        TokensGenerated: len(strings.Split(response, " ")),
        Status:          "completed",
        CreatedAt:       time.Now(),
    }
    
    if err != nil {
        result.Status = "failed"
        result.Error = err.Error()
        return result
    }
    
    // Расчет оценок
    result.QualityScore = s.calculateQualityScore(response, testCase)
    result.CreativityScore = s.calculateCreativityScore(response)
    result.AccuracyScore = s.calculateAccuracyScore(response, testCase.ExpectedOutput)
    
    return result
}
```

### Расчет оценок
```go
func (s *TestService) calculateQualityScore(response string, testCase TestCase) float64 {
    score := 0.0
    
    // Проверка длины ответа
    if len(response) > 10 && len(response) < 500 {
        score += 2.0
    }
    
    // Проверка на наличие ключевых слов
    keywords := []string{"сила", "тьма", "свет", "ситх", "джедай"}
    for _, keyword := range keywords {
        if strings.Contains(strings.ToLower(response), keyword) {
            score += 1.0
        }
    }
    
    // Проверка на философский контент
    philosophicalWords := []string{"что", "как", "почему", "когда", "где"}
    for _, word := range philosophicalWords {
        if strings.Contains(strings.ToLower(response), word) {
            score += 0.5
        }
    }
    
    // Нормализация к шкале 0-10
    return math.Min(score, 10.0)
}

func (s *TestService) calculateCreativityScore(response string) float64 {
    score := 0.0
    
    // Проверка на уникальность слов
    words := strings.Fields(response)
    uniqueWords := make(map[string]bool)
    for _, word := range words {
        uniqueWords[strings.ToLower(word)] = true
    }
    
    uniqueness := float64(len(uniqueWords)) / float64(len(words))
    score += uniqueness * 5.0
    
    // Проверка на метафоры и образы
    metaphors := []string{"как", "словно", "подобно", "напоминает"}
    for _, metaphor := range metaphors {
        if strings.Contains(strings.ToLower(response), metaphor) {
            score += 1.0
        }
    }
    
    // Проверка на эмоциональность
    emotionalWords := []string{"сила", "мощь", "великий", "могущественный", "грозный"}
    for _, word := range emotionalWords {
        if strings.Contains(strings.ToLower(response), word) {
            score += 0.5
        }
    }
    
    return math.Min(score, 10.0)
}

func (s *TestService) calculateAccuracyScore(response string, expected string) float64 {
    if expected == "" {
        return 5.0 // Средняя оценка если нет ожидаемого результата
    }
    
    // Простое сравнение по ключевым словам
    expectedWords := strings.Fields(strings.ToLower(expected))
    responseWords := strings.Fields(strings.ToLower(response))
    
    matches := 0
    for _, expectedWord := range expectedWords {
        for _, responseWord := range responseWords {
            if expectedWord == responseWord {
                matches++
                break
            }
        }
    }
    
    accuracy := float64(matches) / float64(len(expectedWords))
    return accuracy * 10.0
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
        return nil, fmt.Errorf("не найдено метрик для моделей")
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

### Генерация рекомендаций
```go
func (s *TestService) generateRecommendations(metrics []*ModelMetrics) []string {
    var recommendations []string
    
    // Анализ лучших характеристик
    bestQuality := s.findBestModel(metrics, func(m *ModelMetrics) float64 { return m.AverageQuality })
    bestSpeed := s.findBestModel(metrics, func(m *ModelMetrics) float64 { return -m.AverageTime }) // Отрицательное время для поиска минимального
    bestCreativity := s.findBestModel(metrics, func(m *ModelMetrics) float64 { return m.AverageCreativity })
    
    if bestQuality != nil {
        recommendations = append(recommendations, 
            fmt.Sprintf("Для высокого качества используй %s (%.2f/10)", 
                       bestQuality.ModelName, bestQuality.AverageQuality))
    }
    
    if bestSpeed != nil {
        recommendations = append(recommendations, 
            fmt.Sprintf("Для быстрых ответов используй %s (%.2fs)", 
                       bestSpeed.ModelName, bestSpeed.AverageTime))
    }
    
    if bestCreativity != nil {
        recommendations = append(recommendations, 
            fmt.Sprintf("Для творческих задач используй %s (%.2f/10)", 
                       bestCreativity.ModelName, bestCreativity.AverageCreativity))
    }
    
    // Анализ стоимости
    localModels := s.filterLocalModels(metrics)
    if len(localModels) > 0 {
        recommendations = append(recommendations, 
            "Для экономии используй локальные модели (бесплатно)")
    }
    
    return recommendations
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
        return nil, fmt.Errorf("тестовый набор %s не найден", testSuite)
    }
    
    // Запуск тестов
    go s.runTestCases(test, suite.TestCases)
    
    return test, nil
}

func (s *TestService) runTestCases(test *ModelTest, testCases []TestCase) {
    for _, testCase := range testCases {
        result := s.runTestCase(test, testCase)
        if err := s.resultRepo.Save(result); err != nil {
            s.logger.Error("ошибка сохранения результата теста", "error", err)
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

### Параллельное тестирование
```go
func (s *TestService) runTestCasesParallel(test *ModelTest, testCases []TestCase) {
    var wg sync.WaitGroup
    semaphore := make(chan struct{}, 5) // Ограничение на 5 параллельных тестов
    
    for _, testCase := range testCases {
        wg.Add(1)
        go func(tc TestCase) {
            defer wg.Done()
            
            semaphore <- struct{}{} // Захват семафора
            defer func() { <-semaphore }() // Освобождение семафора
            
            result := s.runTestCase(test, tc)
            if err := s.resultRepo.Save(result); err != nil {
                s.logger.Error("ошибка сохранения результата теста", "error", err)
            }
        }(testCase)
    }
    
    wg.Wait()
}
```

## Метрики и анализ

### Расчет метрик
```go
func (s *TestService) calculateMetrics(results []*TestResult) *ModelMetrics {
    if len(results) == 0 {
        return &ModelMetrics{}
    }
    
    qualityScores := make([]float64, len(results))
    creativityScores := make([]float64, len(results))
    accuracyScores := make([]float64, len(results))
    responseTimes := make([]float64, len(results))
    
    successCount := 0
    
    for i, result := range results {
        qualityScores[i] = result.QualityScore
        creativityScores[i] = result.CreativityScore
        accuracyScores[i] = result.AccuracyScore
        responseTimes[i] = result.ResponseTime
        
        if result.Status == "completed" {
            successCount++
        }
    }
    
    return &ModelMetrics{
        ModelName:        results[0].ModelName,
        TotalTests:       len(results),
        SuccessRate:      float64(successCount) / float64(len(results)) * 100,
        AverageQuality:   Mean(qualityScores),
        AverageCreativity: Mean(creativityScores),
        AverageAccuracy:  Mean(accuracyScores),
        AverageTime:      Mean(responseTimes),
        BestResult:       s.findBestResult(results),
        WorstResult:      s.findWorstResult(results),
        CreatedAt:        time.Now(),
    }
}
```

### Статистический анализ
```go
func (s *TestService) performStatisticalAnalysis(metrics []*ModelMetrics) *StatisticalAnalysis {
    analysis := &StatisticalAnalysis{
        TotalModels: len(metrics),
        CreatedAt:   time.Now(),
    }
    
    // Сбор данных для анализа
    qualityScores := make([]float64, 0)
    responseTimes := make([]float64, 0)
    
    for _, m := range metrics {
        qualityScores = append(qualityScores, m.AverageQuality)
        responseTimes = append(responseTimes, m.AverageTime)
    }
    
    // Расчет статистики
    analysis.QualityStats = &ScoreStats{
        Mean:   Mean(qualityScores),
        Median: Median(qualityScores),
        StdDev: StandardDeviation(qualityScores),
        Min:    Min(qualityScores),
        Max:    Max(qualityScores),
    }
    
    analysis.ResponseTimeStats = &ScoreStats{
        Mean:   Mean(responseTimes),
        Median: Median(responseTimes),
        StdDev: StandardDeviation(responseTimes),
        Min:    Min(responseTimes),
        Max:    Max(responseTimes),
    }
    
    // Корреляция между качеством и временем
    analysis.QualityTimeCorrelation = Correlation(qualityScores, responseTimes)
    
    return analysis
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
    err = createTables(db)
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

## Производительность

### Оптимизация запросов
```go
func (r *TestResultRepository) GetResultsByModelAndDateRange(modelName string, start, end time.Time) ([]*TestResult, error) {
    query := `SELECT id, test_id, test_case, input, expected_output, actual_output, 
                     quality_score, creativity_score, accuracy_score, response_time, 
                     tokens_generated, status, error, created_at 
              FROM test_results 
              WHERE model_name = ? AND created_at BETWEEN ? AND ? 
              ORDER BY created_at DESC`
    
    rows, err := r.db.Query(query, modelName, start, end)
    if err != nil {
        return nil, err
    }
    defer rows.Close()
    
    var results []*TestResult
    for rows.Next() {
        var result TestResult
        err := rows.Scan(&result.ID, &result.TestID, &result.TestCase, &result.Input,
                        &result.ExpectedOutput, &result.ActualOutput, &result.QualityScore,
                        &result.CreativityScore, &result.AccuracyScore, &result.ResponseTime,
                        &result.TokensGenerated, &result.Status, &result.Error, &result.CreatedAt)
        if err != nil {
            return nil, err
        }
        results = append(results, &result)
    }
    
    return results, nil
}
```

### Кэширование результатов
```go
type TestResultCache struct {
    cache map[string][]*TestResult
    mutex sync.RWMutex
    ttl   time.Duration
}

func (c *TestResultCache) Get(key string) ([]*TestResult, bool) {
    c.mutex.RLock()
    defer c.mutex.RUnlock()
    
    results, exists := c.cache[key]
    if !exists {
        return nil, false
    }
    
    // Проверка TTL
    if len(results) > 0 && time.Since(results[0].CreatedAt) > c.ttl {
        delete(c.cache, key)
        return nil, false
    }
    
    return results, true
}

func (c *TestResultCache) Set(key string, results []*TestResult) {
    c.mutex.Lock()
    defer c.mutex.Unlock()
    
    c.cache[key] = results
}
```

## Безопасность

### Валидация тестовых случаев
```go
func validateTestCase(testCase TestCase) error {
    if testCase.ID == "" {
        return fmt.Errorf("ID тестового случая не может быть пустым")
    }
    
    if testCase.Input == "" {
        return fmt.Errorf("входные данные не могут быть пустыми")
    }
    
    if len(testCase.Input) > 1000 {
        return fmt.Errorf("входные данные слишком длинные")
    }
    
    if testCase.Weight < 0 || testCase.Weight > 10 {
        return fmt.Errorf("вес должен быть между 0 и 10")
    }
    
    return nil
}
```

### Ограничение ресурсов
```go
type TestResourceLimiter struct {
    maxConcurrentTests int
    maxTestDuration    time.Duration
    currentTests       map[string]time.Time
    mutex              sync.RWMutex
}

func (trl *TestResourceLimiter) CanStartTest(testID string) bool {
    trl.mutex.Lock()
    defer trl.mutex.Unlock()
    
    // Проверка количества активных тестов
    if len(trl.currentTests) >= trl.maxConcurrentTests {
        return false
    }
    
    // Проверка времени выполнения
    if startTime, exists := trl.currentTests[testID]; exists {
        if time.Since(startTime) > trl.maxTestDuration {
            delete(trl.currentTests, testID)
            return false
        }
    }
    
    trl.currentTests[testID] = time.Now()
    return true
}

func (trl *TestResourceLimiter) FinishTest(testID string) {
    trl.mutex.Lock()
    defer trl.mutex.Unlock()
    
    delete(trl.currentTests, testID)
}
```