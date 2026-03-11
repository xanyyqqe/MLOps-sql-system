------------------------ roles
INSERT INTO roles(role_id, role_name, role_description)
VALUES 
	(10, 'Data Scientist', 'working with models and experiments'),
	(20, 'ML Engineer', 'working on deployes'),
	(30, 'DBA', 'working with database'),
	(40, 'Auditor', 'preparing reports');
	
------------------------ users 500 rows
WITH names AS (
    SELECT unnest(ARRAY[
        'Алексей', 'Дмитрий', 'Михаил', 'Андрей', 'Сергей',
        'Анна', 'Елена', 'Ольга', 'Наталья', 'Татьяна'
    ]) as first_name
),
surnames AS (
    SELECT unnest(ARRAY[
        'Иванов', 'Петров', 'Сидоров', 'Смирнов', 'Кузнецов',
        'Попова', 'Васильева', 'Павлова', 'Николаева', 'Морозова'
    ]) as last_name
),
role_ids AS (
    SELECT unnest(ARRAY[10, 20, 30, 40]) as role_id
)
INSERT INTO users (role_id, full_name, email, password_hash, authorization_date)
SELECT 
    (ARRAY[10, 20, 30, 40])[floor(random() * 4 + 1)] as role_id,
    first_name || ' ' || last_name,
    lower(first_name || '.' || last_name || '_' || generate_series || '@company.com'),
    md5(random()::TEXT),
    NOW() - (random() * interval '90 days')
FROM names, surnames, generate_series(1, 5)
LIMIT 500;


------------------------ experiments 1500 rows
WITH random_users AS (
    SELECT user_id 
    FROM users 
    ORDER BY random() 
    LIMIT 100
),
experiment_prefix AS (
    SELECT unnest(ARRAY[
        'test', 'prod', 'dev', 'ml', 'ai', 'cv', 'nlp', 
        'recsys', 'ranking', 'clustering', 'regression', 'classification'
    ]) as prefix
)
INSERT INTO experiments (status, created_by, start_date, experiment_name)
SELECT 
    (ARRAY['active', 'completed', 'archived', 'aborted'])[floor(random() * 4 + 1)],
    (SELECT user_id FROM random_users ORDER BY random() LIMIT 1),
    NOW() - (random() * interval '180 days'),
    prefix || '_' || 
    to_char(NOW() - (random() * interval '180 days'), 'MMDD') || '_' ||
    chr(floor(random() * 26 + 65)::INT) || 
    chr(floor(random() * 26 + 65)::INT)
FROM experiment_prefix, generate_series(1, 1500/12) 
LIMIT 1500;


---------------------datasets 800 rows
WITH random_users AS (
    SELECT user_id FROM users ORDER BY random() LIMIT 100
)
INSERT INTO datasets (data_version, way_to_data, registration_date, dataset_name, data_size, created_by)
SELECT 
    'v' || floor(random() * 5 + 1)::TEXT || '.' || floor(random() * 10)::TEXT as data_version,
    (ARRAY['s3://bucket/', '/local/data/', 'hdfs://cluster/', 'https://storage/'])[floor(random() * 4 + 1)] ||
    'dataset_' || floor(random() * 1000)::TEXT || '.csv' as way_to_data,
    NOW() - (random() * interval '200 days') as registration_date,
    (ARRAY['train', 'test', 'valid', 'raw', 'processed'])[floor(random() * 5 + 1)] || 
    '_' || floor(random() * 100)::TEXT as dataset_name,
    floor(random() * 10000 + 100)::INT as data_size,
    (SELECT user_id FROM random_users ORDER BY random() LIMIT 1)
FROM generate_series(1, 800);


---------------------runs 3000 rows
WITH random_experiments AS (
    SELECT experiment_id FROM experiments ORDER BY random() LIMIT 500
),
random_users AS (
    SELECT user_id FROM users ORDER BY random() LIMIT 200
),
random_datasets AS (
    SELECT dataset_id FROM datasets ORDER BY random() LIMIT 400
)
INSERT INTO runs (experiment_id, launch_date, runned_by, dataset_id)
SELECT 
    (SELECT experiment_id FROM random_experiments ORDER BY random() LIMIT 1),
    NOW() - (random() * interval '150 days') as launch_date,
    (SELECT user_id FROM random_users ORDER BY random() LIMIT 1),
    (SELECT dataset_id FROM random_datasets ORDER BY random() LIMIT 1)
FROM generate_series(1, 3000);


----------------------metrics 15000 rows
WITH run_metrics AS (
    SELECT 
        runs.run_id,
        metric_name,
        epoch as training_epoch,
        row_number() OVER (ORDER BY random()) as rn
    FROM (
        SELECT DISTINCT run_id 
        FROM runs 
        LIMIT 800
    ) as runs,
    unnest(ARRAY['loss', 'accuracy', 'precision', 'recall', 'f1', 'auc', 'mse', 'mae']) as metric_name,
    generate_series(1, 40) as epoch
)
INSERT INTO metrics (metric_name, metric_value, training_epoch, run_id)
SELECT 
    metric_name,
    (random() * 100)::DECIMAL(15,6),
    training_epoch,
    run_id
FROM run_metrics
WHERE rn <= 15000;


----------------------parameters 12000
WITH random_runs AS (
    SELECT run_id FROM runs ORDER BY random() LIMIT 1000
)
INSERT INTO parameters (param_name, param_value, run_id)
SELECT
    (ARRAY['lr', 'batch_size', 'epochs', 'dropout', 'hidden_size', 'optimizer'])[floor(random() * 6 + 1)] as param_name,
    CASE
        WHEN random() < 0.3 THEN (random() * 0.1)::DECIMAL(15,6)
        WHEN random() < 0.6 THEN floor(random() * 100 + 1)::DECIMAL(15,6)
        ELSE random() * 1000::DECIMAL(15,6)
    END as param_value,
    (SELECT run_id FROM random_runs ORDER BY random() LIMIT 1)
FROM generate_series(1, 12000)
ON CONFLICT (run_id, param_name) DO NOTHING;


---------------------models 1000 rows
WITH random_runs AS (
    SELECT run_id FROM runs ORDER BY random() LIMIT 500
),
random_users AS (
    SELECT user_id FROM users ORDER BY random() LIMIT 200
)
INSERT INTO models (model_version, status, artifact_way, creation_date, run_id, model_size, created_by)
SELECT 
    'v' || floor(random() * 3 + 1)::TEXT || '.' || floor(random() * 10)::TEXT || '.' || floor(random() * 20)::TEXT as model_version,
    (ARRAY['experimental', 'staging', 'production', 'archived', 'failed'])[floor(random() * 5 + 1)] as status,
    's3://models/' || 
    'model_' || to_char(NOW() - (random() * interval '100 days'), 'YYYYMMDD') || 
    '_v' || floor(random() * 5 + 1)::TEXT || '.pkl' as artifact_way,
    NOW() - (random() * interval '100 days') as creation_date,
    (SELECT run_id FROM random_runs ORDER BY random() LIMIT 1),
    floor(random() * 5000 + 100)::BIGINT as model_size, 
    (SELECT user_id FROM random_users ORDER BY random() LIMIT 1)
FROM generate_series(1, 1000);


---------------------comments ?? rows
WITH random_users AS (
    SELECT user_id FROM users ORDER BY random() LIMIT 200
),
random_experiments AS (
    SELECT experiment_id FROM experiments ORDER BY random() LIMIT 400
),
random_models AS (
    SELECT model_id FROM models ORDER BY random() LIMIT 300
),
comment_data AS (
    SELECT
        (ARRAY[
            'Нужно проверить результаты',
            'Отличный эксперимент!',
            'Попробуй изменить learning rate',
            'Модель переобучается',
            'Качество на валидации выросло',
            'Стоит добавить аугментацию',
            'Не сходится loss',
            'Лучший результат за неделю'
        ])[floor(random() * 8 + 1)] as text,
        random() < 0.2 as edited,
        (SELECT user_id FROM random_users ORDER BY random() LIMIT 1) as author,
        CASE
            WHEN random() < 0.6 THEN (SELECT experiment_id FROM random_experiments ORDER BY random() LIMIT 1)
            ELSE NULL
        END as experiment_id,
        CASE
            WHEN random() >= 0.6 THEN (SELECT model_id FROM random_models ORDER BY random() LIMIT 1)
            ELSE NULL
        END as model_id
    FROM generate_series(1, 2000)
)
INSERT INTO comments (text, edited, author, experiment_id, model_id)
SELECT
    text,
    edited,
    author,
    experiment_id,
    model_id
FROM comment_data
WHERE
    (experiment_id IS NOT NULL AND model_id IS NULL) OR
    (experiment_id IS NULL AND model_id IS NOT NULL);



----------------------deploy 500 rows
WITH random_models AS (
    SELECT model_id FROM models WHERE status IN ('staging', 'production') ORDER BY random() LIMIT 200
),
random_users AS (
    SELECT user_id FROM users ORDER BY random() LIMIT 100
)
INSERT INTO deploy (environment, deploy_date, model_id, deployed_by, status, deploy_version)
SELECT 
    (ARRAY['dev', 'staging', 'prod', 'test'])[floor(random() * 4 + 1)] as environment,
    NOW() - (random() * interval '60 days') as deploy_date,
    (SELECT model_id FROM random_models ORDER BY random() LIMIT 1),
    (SELECT user_id FROM random_users ORDER BY random() LIMIT 1),
    (ARRAY['active', 'inactive', 'failed', 'rolling'])[floor(random() * 4 + 1)] as status,
    'v' || floor(random() * 5 + 1)::TEXT || '.' || floor(random() * 10)::TEXT as deploy_version
FROM generate_series(1, 500);


-------------CHECK INSERTS 
SELECT 'roles' AS table_name, COUNT(*) AS row_count, (SELECT row_to_json(r) FROM roles r LIMIT 1) AS sample_row FROM roles
UNION ALL SELECT 'users', COUNT(*), (SELECT row_to_json(u) FROM users u LIMIT 1) FROM users
UNION ALL SELECT 'experiments', COUNT(*), (SELECT row_to_json(e) FROM experiments e LIMIT 1) FROM experiments
UNION ALL SELECT 'datasets', COUNT(*), (SELECT row_to_json(d) FROM datasets d LIMIT 1) FROM datasets
UNION ALL SELECT 'runs', COUNT(*), (SELECT row_to_json(r) FROM runs r LIMIT 1) FROM runs
UNION ALL SELECT 'metrics', COUNT(*), (SELECT row_to_json(m) FROM metrics m LIMIT 1) FROM metrics
UNION ALL SELECT 'parameters', COUNT(*), (SELECT row_to_json(p) FROM parameters p LIMIT 1) FROM parameters
UNION ALL SELECT 'models', COUNT(*), (SELECT row_to_json(m) FROM models m LIMIT 1) FROM models
UNION ALL SELECT 'comments', COUNT(*), (SELECT row_to_json(c) FROM comments c LIMIT 1) FROM comments
UNION ALL SELECT 'deploy', COUNT(*), (SELECT row_to_json(d) FROM deploy d LIMIT 1) FROM deploy;


