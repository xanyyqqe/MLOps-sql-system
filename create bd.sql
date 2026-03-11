CREATE TABLE IF NOT EXISTS roles(
	role_id INT PRIMARY KEY,
	role_name VARCHAR(30),
	role_description TEXT
);

CREATE TABLE IF NOT EXISTS users(
	user_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	role_id INT NOT NULL,
	full_name VARCHAR(100) NOT NULL,
	email VARCHAR(50) UNIQUE NOT NULL,
	password_hash VARCHAR(255) NOT NULL,
	authorization_date TIMESTAMP NOT NULL,
	FOREIGN KEY(role_id) REFERENCES roles(role_id)
);

CREATE TABLE IF NOT EXISTS experiments(
	experiment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	status VARCHAR(20) NOT NULL,
	created_by UUID NOT NULL,
	start_date TIMESTAMP NOT NULL,
	experiment_name VARCHAR(30),
	FOREIGN KEY (created_by) REFERENCES users(user_id),
	CONSTRAINT check_experiment_status 
		CHECK (status IN ('active', 'completed', 'archived', 'aborted'))
);

CREATE TABLE IF NOT EXISTS datasets(
	dataset_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	data_version varchar(30) NOT NULL,
	way_to_data VARCHAR(50) NOT NULL,
	registration_date TIMESTAMP NOT NULL,
	dataset_name VARCHAR(20),
	data_size INT,
	created_by UUID,
	FOREIGN KEY(created_by) REFERENCES users(user_id)
);

CREATE TABLE IF NOT EXISTS runs(
	run_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	experiment_id UUID NOT NULL,
	launch_date TIMESTAMP NOT NULL,
	runned_by UUID,
	dataset_id UUID,
	FOREIGN KEY (experiment_id) REFERENCES experiments(experiment_id),
	FOREIGN KEY(runned_by) REFERENCES users(user_id),
	FOREIGN KEY(dataset_id) REFERENCES datasets(dataset_id)
);

CREATE TABLE IF NOT EXISTS metrics(
	metric_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	metric_name VARCHAR(30) NOT NULL,
	metric_value DECIMAL(15, 6) NOT NULL,
	training_epoch INT NOT NULL,
	run_id UUID NOT NULL,
	FOREIGN KEY (run_id) REFERENCES runs(run_id),
	CONSTRAINT unique_run_name_epoch UNIQUE(metric_name, run_id, training_epoch)
);

CREATE TABLE IF NOT EXISTS parameters(
	param_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	param_name VARCHAR(30) NOT NULL,
	param_value DECIMAL(15, 6) NOT NULL,
	run_id UUID NOT NULL,
	FOREIGN KEY (run_id) REFERENCES runs(run_id),
	CONSTRAINT unique_run_name UNIQUE(run_id, param_name)
);

CREATE TABLE IF NOT EXISTS models(
	model_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	model_version VARCHAR(20) NOT NULL,
	status VARCHAR(20) NOT NULL,
	artifact_way VARCHAR(500) NOT NULL,
	creation_date TIMESTAMP NOT NULL,
	run_id UUID,
	model_size BIGINT,
	created_by UUID,
	FOREIGN KEY(created_by) REFERENCES users(user_id),
	FOREIGN KEY(run_id) REFERENCES runs(run_id),
	CONSTRAINT check_model_status 
		CHECK (status IN ('experimental', 'staging', 'production', 'archived', 'failed')),
	CONSTRAINT check_model_size
		CHECK (model_size > 0)
);

CREATE TABLE IF NOT EXISTS comments(
	comment_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	text TEXT NOT NULL,
	edited BOOL DEFAULT FALSE,
	author UUID NOT NULL,
	experiment_id UUID,
	model_id UUID,
	FOREIGN KEY (author) REFERENCES users(user_id),
	CONSTRAINT experiment_or_model CHECK(
		(experiment_id IS NOT NULL AND model_id IS NULL) OR
		(experiment_id IS NULL AND model_id IS NOT NULL)
	)
);

CREATE TABLE IF NOT EXISTS deploy(
	deploy_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
	environment VARCHAR(30) NOT NULL,
	deploy_date TIMESTAMP NOT NULL,
	model_id UUID NOT NULL,
	deployed_by UUID,
	status VARCHAR(20),
	deploy_version VARCHAR(20),
	FOREIGN KEY (model_id) REFERENCES models(model_id),
	FOREIGN KEY (deployed_by) REFERENCES users(user_id),
	CONSTRAINT check_deploy_status
		CHECK (status in ('active', 'inactive', 'failed', 'rolling'))
);
