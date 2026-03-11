-- Runs must be attached to 'active' or 'aborted' experiments
CREATE OR REPLACE FUNCTION validate_runs()
RETURNS TRIGGER
AS $$
DECLARE 
    current_status VARCHAR(20);
BEGIN 
    SELECT status INTO current_status
    FROM experiments
    WHERE experiment_id = NEW.experiment_id;

    IF current_status IN ('completed', 'archived') THEN 
        RAISE EXCEPTION 'ERROR: experiment is %', current_status;
    END IF;

    RETURN NEW; 
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER validate_runs_status
BEFORE INSERT ON runs
FOR EACH ROW
EXECUTE FUNCTION validate_runs();


-- Run launch must be dated after experiment starts
CREATE OR REPLACE FUNCTION run_start_date()
RETURNS TRIGGER
AS $$
DECLARE experiment_start_date TIMESTAMP;
BEGIN
	SELECT start_date INTO experiment_start_date
	FROM experiments
	WHERE experiments.experiment_id = NEW.experiment_id;

	IF experiment_start_date > NEW.launch_date
	THEN RAISE EXCEPTION 'EXCEPTION: Experiment startes at %', experiment_start_date;
	END IF;

	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER check_run_date
BEFORE INSERT ON runs
FOR EACH ROW
EXECUTE FUNCTION run_start_date();


-- New model version should be increased compared to old one
CREATE OR REPLACE FUNCTION check_model_version()
RETURNS TRIGGER
AS $$
BEGIN
	IF NEW.model_version < OLD.model_version
		THEN RAISE EXCEPTION 'EXCEPTION: New version is %, but old version is %',
			NEW.model_version, OLD.model_version;
	END IF;

	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER model_version_no_decrease
BEFORE UPDATE on models
FOR EACH ROW
EXECUTE FUNCTION check_model_version();


-- New DEPLOY version should be increased compared to old one
CREATE OR REPLACE FUNCTION check_deploy_version()
RETURNS TRIGGER
AS $$
BEGIN
	IF NEW.deploy_version < OLD.deploy_version
		THEN RAISE EXCEPTION 'EXCEPTION: New version is %, but old version is %',
			NEW.deploy_version, OLD.deploy_version;
	END IF;

	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER deploy_version_no_decrease
BEFORE UPDATE on deploy
FOR EACH ROW
EXECUTE FUNCTION check_deploy_version();


-- Model cant go from experimatal to production directly
CREATE OR REPLACE FUNCTION verify_production()
RETURNS TRIGGER
AS $$
BEGIN
	IF OLD.status = 'experimental' AND NEW.status = 'production'
		THEN RAISE EXCEPTION 'Model must be staging first';
	END IF;
	RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER verify_model_status
BEFORE UPDATE ON models
FOR EACH ROW
EXECUTE FUNCTION verify_production();

-- User shouldn't be deleted is it has active experiments
CREATE OR REPLACE FUNCTION prevent_user_deletion()
RETURNS TRIGGER
AS $$
DECLARE found_exp_id UUID;
BEGIN
	SELECT experiment_id INTO found_exp_id from experiments 
	where created_by = OLD.user_id AND status = 'active' LIMIT 1;

	IF found_exp_id IS NOT NULL
	THEN RAISE EXCEPTION 'ERROR: User has active experiments %', found_exp_id;
	END IF;	

	RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_prevent_user_deletion
BEFORE DELETE ON users
FOR EACH ROW
EXECUTE FUNCTION prevent_user_deletion();


-- Cascade deletion for runs
CREATE OR REPLACE FUNCTION cascade_run_delete()
RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM metrics WHERE run_id = OLD.run_id;
    DELETE FROM parameters WHERE run_id = OLD.run_id;
    DELETE FROM models WHERE run_id = OLD.run_id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER cascade_run_delete
AFTER DELETE ON runs
FOR EACH ROW 
EXECUTE FUNCTION cascade_run_delete();


-- Cascade deletion for experiments
CREATE OR REPLACE FUNCTION cascade_experiment_delete()
RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM runs WHERE experiment_id = OLD.experiment_id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER cascade_experiment_delete
AFTER DELETE ON experiments
FOR EACH ROW 
EXECUTE FUNCTION cascade_experiment_delete();


-- Cascade deletion deploys
CREATE OR REPLACE FUNCTION cascade_model_delete()
RETURNS TRIGGER AS $$
BEGIN
    DELETE FROM deploy WHERE model_id = OLD.model_id;
    DELETE FROM comments WHERE model_id = OLD.model_id;
    RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_cascade_model_delete
AFTER DELETE ON models
FOR EACH ROW 
EXECUTE FUNCTION cascade_model_delete();


-- Deployed models and models in production shouldn't be deleted
CREATE OR REPLACE FUNCTION prevent_model_deletion()
RETURNS TRIGGER
AS $$
DECLARE active_deployment UUID;
BEGIN
	IF OLD.status = 'production'
	THEN RAISE EXCEPTION 'EXCEPTION: Model is in production';
	END IF;
	
	SELECT deploy_id INTO active_deployment
	FROM deploy WHERE deploy.model_id = OLD.model_id
	AND deploy.status = 'active' LIMIT 1;

	IF active_deployment IS NOT NULL
	THEN RAISE EXCEPTION 'EXCEPTION: Model has active deploy %', active_deployment;
	END IF;

	RETURN OLD;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER model_deletion
BEFORE DELETE ON models
FOR EACH ROW
EXECUTE FUNCTION prevent_model_deletion();