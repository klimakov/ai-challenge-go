# Обучение для Day 4

## Статистика в Go

### Основы статистики
```go
import "golang.org/x/exp/slices"

// Среднее арифметическое
func Mean(data []float64) float64 {
    if len(data) == 0 {
        return 0
    }
    
    sum := 0.0
    for _, value := range data {
        sum += value
    }
    
    return sum / float64(len(data))
}

// Медиана
func Median(data []float64) float64 {
    if len(data) == 0 {
        return 0
    }
    
    sorted := make([]float64, len(data))
    copy(sorted, data)
    slices.Sort(sorted)
    
    n := len(sorted)
    if n%2 == 0 {
        return (sorted[n/2-1] + sorted[n/2]) / 2
    }
    
    return sorted[n/2]
}

// Стандартное отклонение
func StandardDeviation(data []float64) float64 {
    if len(data) == 0 {
        return 0
    }
    
    mean := Mean(data)
    sum := 0.0
    
    for _, value := range data {
        diff := value - mean
        sum += diff * diff
    }
    
    variance := sum / float64(len(data))
    return math.Sqrt(variance)
}
```

### Корреляция
```go
// Коэффициент корреляции Пирсона
func Correlation(x, y []float64) float64 {
    if len(x) != len(y) || len(x) == 0 {
        return 0
    }
    
    meanX := Mean(x)
    meanY := Mean(y)
    
    var numerator, sumXSquared, sumYSquared float64
    
    for i := 0; i < len(x); i++ {
        diffX := x[i] - meanX
        diffY := y[i] - meanY
        
        numerator += diffX * diffY
        sumXSquared += diffX * diffX
        sumYSquared += diffY * diffY
    }
    
    denominator := math.Sqrt(sumXSquared * sumYSquared)
    if denominator == 0 {
        return 0
    }
    
    return numerator / denominator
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
        
        avgScore := Mean(scores)
        stdDev := StandardDeviation(scores)
        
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

### T-тест для сравнения
```go
func TTest(sample1, sample2 []float64) (float64, error) {
    if len(sample1) == 0 || len(sample2) == 0 {
        return 0, fmt.Errorf("пустые выборки")
    }
    
    mean1 := Mean(sample1)
    mean2 := Mean(sample2)
    
    var1 := Variance(sample1)
    var2 := Variance(sample2)
    
    n1 := float64(len(sample1))
    n2 := float64(len(sample2))
    
    // Объединенная дисперсия
    pooledVar := ((n1-1)*var1 + (n2-1)*var2) / (n1 + n2 - 2)
    
    // Стандартная ошибка разности
    seDiff := math.Sqrt(pooledVar * (1/n1 + 1/n2))
    
    if seDiff == 0 {
        return 0, fmt.Errorf("нулевая стандартная ошибка")
    }
    
    // T-статистика
    t := (mean1 - mean2) / seDiff
    
    return t, nil
}

func Variance(data []float64) float64 {
    if len(data) == 0 {
        return 0
    }
    
    mean := Mean(data)
    sum := 0.0
    
    for _, value := range data {
        diff := value - mean
        sum += diff * diff
    }
    
    return sum / float64(len(data)-1)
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
        QualityScore:    Mean(qualityScores),
        CreativityScore: Mean(creativityScores),
        ResponseTime:    Mean(responseTimes),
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
    correlations["temperature_quality"] = Correlation(temperatures, qualityScores)
    correlations["temperature_creativity"] = Correlation(temperatures, creativityScores)
    correlations["temperature_time"] = Correlation(temperatures, responseTimes)
    correlations["quality_creativity"] = Correlation(qualityScores, creativityScores)
    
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

### HTML отчеты
```go
const HTMLReportTemplate = `
<!DOCTYPE html>
<html>
<head>
    <title>Отчет эксперимента</title>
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
        <h1>Отчет эксперимента: {{.Experiment.Name}}</h1>
        <p>Сгенерирован: {{.GeneratedAt.Format "2006-01-02 15:04:05"}}</p>
    </div>
    
    <div class="section">
        <h2>Общая статистика</h2>
        <div class="metric">Всего тестов: {{len .Results}}</div>
        <div class="metric">Средняя оценка качества: {{printf "%.2f" .Metrics.QualityScore}}</div>
        <div class="metric">Средняя оценка креативности: {{printf "%.2f" .Metrics.CreativityScore}}</div>
        <div class="metric">Среднее время ответа: {{printf "%.2f" .Metrics.ResponseTime}}с</div>
    </div>
    
    <div class="section">
        <h2>Результаты по тестам</h2>
        <table class="table">
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Качество</th>
                    <th>Креативность</th>
                    <th>Время</th>
                    <th>Токены</th>
                </tr>
            </thead>
            <tbody>
                {{range .Results}}
                <tr>
                    <td>{{.ID}}</td>
                    <td>{{printf "%.2f" .QualityScore}}</td>
                    <td>{{printf "%.2f" .CreativityScore}}</td>
                    <td>{{printf "%.2f" .ResponseTime}}с</td>
                    <td>{{.TokensGenerated}}</td>
                </tr>
                {{end}}
            </tbody>
        </table>
    </div>
</body>
</html>
`
```

## Автоматическое тестирование

### Запуск тестов
```go
func (s *ExperimentService) RunTests(modelName string, testSuite string) (*ModelTest, error) {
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

func (s *ExperimentService) runTestCases(test *ModelTest, testCases []TestCase) {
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

### Выполнение тестового случая
```go
func (s *ExperimentService) runTestCase(test *ModelTest, testCase TestCase) *TestResult {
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
    err = createTables(db)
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

## Производительность

### Оптимизация запросов
```go
func (r *ExperimentRepository) GetExperimentsByDateRange(start, end time.Time) ([]*Experiment, error) {
    query := `SELECT id, name, parameters, question, status, created_at, completed_at 
              FROM experiments 
              WHERE created_at BETWEEN ? AND ? 
              ORDER BY created_at DESC`
    
    rows, err := r.db.Query(query, start, end)
    if err != nil {
        return nil, err
    }
    defer rows.Close()
    
    var experiments []*Experiment
    for rows.Next() {
        var exp Experiment
        var parametersJSON string
        
        err := rows.Scan(&exp.ID, &exp.Name, &parametersJSON, &exp.Question, 
                        &exp.Status, &exp.CreatedAt, &exp.CompletedAt)
        if err != nil {
            return nil, err
        }
        
        // Парсинг JSON параметров
        if err := json.Unmarshal([]byte(parametersJSON), &exp.Parameters); err != nil {
            return nil, err
        }
        
        experiments = append(experiments, &exp)
    }
    
    return experiments, nil
}
```

### Индексы для производительности
```sql
CREATE INDEX idx_experiments_created_at ON experiments(created_at);
CREATE INDEX idx_experiments_status ON experiments(status);
CREATE INDEX idx_test_results_test_id ON test_results(test_id);
CREATE INDEX idx_test_results_created_at ON test_results(created_at);
```

## Безопасность

### Валидация параметров
```go
func validateModelParameters(params ModelParameters) error {
    if params.Temperature < 0.0 || params.Temperature > 2.0 {
        return fmt.Errorf("температура должна быть между 0.0 и 2.0")
    }
    
    if params.TopP < 0.0 || params.TopP > 1.0 {
        return fmt.Errorf("top_p должен быть между 0.0 и 1.0")
    }
    
    if params.MaxTokens < 1 || params.MaxTokens > 4000 {
        return fmt.Errorf("max_tokens должен быть между 1 и 4000")
    }
    
    return nil
}
```

### Ограничение ресурсов
```go
type ResourceLimiter struct {
    maxExperiments int
    maxResults     int
    currentCounts  map[string]int
    mutex          sync.RWMutex
}

func (rl *ResourceLimiter) CanCreateExperiment() bool {
    rl.mutex.RLock()
    defer rl.mutex.RUnlock()
    
    return rl.currentCounts["experiments"] < rl.maxExperiments
}

func (rl *ResourceLimiter) CanCreateResult() bool {
    rl.mutex.RLock()
    defer rl.mutex.RUnlock()
    
    return rl.currentCounts["results"] < rl.maxResults
}
```