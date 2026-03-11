-- Watch run data from every table by its id
CREATE OR REPLACE FUNCTION watch_run_by_id(run_id_arg UUID)
RETURNS TABLE(run UUID, experiment UUID, author UUID, 
models UUID[], metrics UUID[], parameters UUID[])
AS $$
DECLARE models_array UUID[] := '{}';
		metrics_array UUID[] := '{}';
		params_array UUID[] := '{}';
		exp_id UUID; author_id UUID;
BEGIN

	SELECT experiment_id, runned_by INTO exp_id, author_id
    FROM runs 
    WHERE run_id = run_id_arg;
	
	select array_agg(model_id) into models_array from models where run_id = run_id_arg;
	select array_agg(metric_id) into metrics_array from metrics where run_id = run_id_arg;
	select array_agg(param_id) into params_array from parameters where run_id = run_id_arg;

	RETURN QUERY
	SELECT run_id_arg, exp_id, author_id, 
	COALESCE(models_array, '{}'), COALESCE(metrics_array, '{}'), COALESCE(params_array, '{}');
END;
$$ LANGUAGE plpgsql;
--SELECT * FROM watch_run_by_id('cd28cc80-9dc6-4866-9a11-da5692c307fb');

 
-- Watch all models using dataset 
CREATE OR REPLACE FUNCTION watch_models_by_dataset(dataset_id_arg UUID)
RETURNS TABLE (DATASET UUID, model UUID, metric VARCHAR(30), value DECIMAL(15, 6))
AS '
	SELECT dataset_id, model_id, metric_name, metric_value
	FROM models 
	JOIN runs using(run_id)
	LEFT JOIN metrics ON metrics.run_id = runs.run_id 
		
	WHERE dataset_id = dataset_id_arg
	AND metrics.training_epoch = (SELECT MAX(training_epoch) 
									FROM metrics m2 where m2.run_id = metrics.run_id)
' LANGUAGE SQL;


-- Shows how model gradually improves
CREATE OR REPLACE FUNCTION watch_experiments_progression(experiment_id_arg UUID, model_type VARCHAR(20))
RETURNS TABLE(experiment UUID, metric VARCHAR(30), value DECIMAL(15, 6), advance DECIMAL(15, 6), epoch INT)
AS $$
DECLARE advance_value DECIMAL(15, 6);
BEGIN
	IF model_type IN ('classification', 'clustering') THEN
		CREATE TEMP TABLE temp_table AS
		SELECT runs.experiment_id, metric_name, metric_value, 
		metric_value - LAG(metric_value) OVER (
		PARTITION BY metric_name ORDER BY metric_value ASC) AS advance, training_epoch
		FROM runs JOIN metrics USING(run_id)
		WHERE runs.experiment_id = experiment_id_arg
		ORDER BY metric_name, metric_value ASC;
		
	ELSIF model_type = 'regression' THEN
		CREATE TEMP TABLE temp_table AS
		SELECT runs.experiment_id, metric_name, metric_value,
		metric_value - LAG(metric_value) OVER (
		PARTITION BY metric_name ORDER BY metric_value DESC) AS advance, training_epoch
		FROM runs JOIN metrics USING(run_id)
		WHERE runs.experiment_id = experiment_id_arg
		ORDER BY metric_name, metric_value DESC;

	ELSE
		RAISE EXCEPTION 'ERROR: Unknown model type: %', model_type;
	END IF;
	RETURN QUERY
	SELECT * FROM temp_table;

	DROP TABLE temp_table;
END;
$$ LANGUAGE plpgsql;
--SELECT * FROM watch_experiments_progression('f94c4879-1f2f-4842-a930-ecc1ad7e1473', 'classification') ;


-- Shows all new data for a specific day
CREATE OR REPLACE FUNCTION new_data(date_arg VARCHAR(10))
RETURNs TABLE(data_type VARCHAR(20), made_by UUID, id UUID)
AS $$
	SELECT 'experiment', created_by, experiment_id FROM experiments 
	WHERE TO_CHAR(start_date, 'YYYY-MM-DD') = date_arg
	UNION 
	SELECT 'datasets', created_by, dataset_id FROM datasets 
	WHERE TO_CHAR(registration_date, 'YYYY-MM-DD') = date_arg
	UNION 
	SELECT 'runs', runned_by, run_id FROM runs 
	WHERE TO_CHAR(launch_date, 'YYYY-MM-DD') = date_arg
	UNION 
	SELECT 'deploy', deployed_by, deploy_id FROM deploy
	WHERE TO_CHAR(deploy_date, 'YYYY-MM-DD') = date_arg;
$$ LANGUAGE sql;
--SELECT * FROM new_data('2026-01-04');


-- Selects best params found during experiment
CREATE OR REPLACE FUNCTION best_params(experiment_id_arg UUID, model_type VARCHAR DEFAULT 'classification')
RETURNS TABLE(param_name VARCHAR(30), param_value DECIMAL(15, 6))
AS $$
    WITH best_run AS (
        SELECT run_id FROM metrics
        JOIN runs USING(run_id)
        WHERE runs.experiment_id = experiment_id_arg
        GROUP BY run_id
        ORDER BY 
            CASE 
                WHEN model_type = 'classification' THEN MAX(metric_value)
                WHEN model_type = 'regression' THEN MIN(metric_value)
            END DESC NULLS LAST
        LIMIT 1)
    SELECT p.param_name, p.param_value
    FROM parameters p
    LEFT JOIN best_run b ON p.run_id = b.run_id;
$$ LANGUAGE sql;
--select * from best_params('f94c4879-1f2f-4842-a930-ecc1ad7e1473');


-- Showing metrics that are outliers compared to other ones
CREATE EXTENSION IF NOT EXISTS plr;
CREATE OR REPLACE FUNCTION find_outliers(experiment_id_arg UUID, threshold FLOAT DEFAULT 3)
RETURNS TABLE(run_id UUID, metric_name TEXT, metric_value FLOAT, z_score FLOAT)
AS $$
    df <- pg.spi.exec(sprintf("
        SELECT m.run_id::TEXT, m.metric_name, m.metric_value::FLOAT
        FROM metrics m
        JOIN runs r ON m.run_id = r.run_id
        WHERE r.experiment_id = '%s'", experiment_id_arg))
    
    df$run_id <- as.character(df$run_id)
    df$z_score <- unlist(by(df, df$metric_name, function(group) {
        (group$metric_value - mean(group$metric_value, na.rm = TRUE)) / 
        sd(group$metric_value, na.rm = TRUE)
    }))
    
    outliers <- df[abs(df$z_score) > threshold, 
                   c("run_id", "metric_name", "metric_value", "z_score")]
    return(outliers)
$$ LANGUAGE plr;
--SELECT * FROM find_outliers('7dd0082e-d509-4691-900d-b21d8a39bf55');


-- Change status of deploys using certain model
CREATE OR REPLACE PROCEDURE change_deploy_status_by_model(deploy_status VARCHAR(20), model_id_arg UUID)
AS $$
BEGIN
	IF deploy_status IN ('active', 'inactive', 'failed', 'rolling')
	THEN UPDATE deploy
		 SET status = deploy_status
		 WHERE model_id = model_id_arg;
	ELSE RAISE NOTICE 'you set % status', deploy_status;
	END IF;
END;
$$ LANGUAGE plpgsql;


-- Archives experiments (more than 7 days since now, for example)
CREATE OR REPLACE PROCEDURE archive_old_experiments(days_threshold INT)
LANGUAGE plpgsql
AS $$
BEGIN
    UPDATE experiments 
    SET status = 'archived'
    WHERE status = 'completed' 
    AND start_date < NOW() - (days_threshold || ' days')::INTERVAL;
    
    RAISE NOTICE 'Archived experiments older than % days', days_threshold;
END;
$$;



