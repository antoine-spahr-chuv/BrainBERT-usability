# Job Template README

This directory provides a template for creating robust, maintainable, and decoupled jobs. The structure is designed to separate the core application logic from the infrastructure-specific submission logic, allowing for easy local testing and scalable deployment on an HPC cluster like CSCS.

## Directory Structure

The template is organized into two main parts:

```
template/
├── cscs/             # Infrastructure-specific code for CSCS (SLURM)
│   ├── config/
│   │   └── hpc_config.yaml  # SLURM parameters and environment settings
│   ├── launch.sh          # (Optional) Launcher for restricted login nodes
│   ├── run_on_node.sh     # Main script executed by SLURM on the compute node
│   └── submit.py          # Smart script to submit the job to SLURM
│
├── local/            # Core application code (infrastructure-agnostic)
│   ├── config/
│   │   └── app_config.yaml  # Parameters for your Python application
│   ├── main.py            # The main Python script for your job
│   └── pyproject.toml     # Python project dependencies (using Poetry)
│
└── README.md         # This file
```

- **`local/`**: Contains the pure Python code for your task. It should be runnable on its own, without any knowledge of SLURM or HPC environments.
- **`cscs/`**: Contains all the scripts and configurations needed to run the `local/` application on the CSCS SLURM cluster.

## How It Works

### 1. The Core Logic (`local/`)

- **`main.py`**: This is the entry point for your application. It reads its configuration from a YAML file.
- **`config/app_config.yaml`**: Defines the parameters for `main.py`, such as model names, file paths, or hyperparameters.
- **`pyproject.toml`**: Manages Python dependencies using [Poetry](https://python-poetry.org/).

You can develop and test your code locally in this directory:

```bash
cd local
# poetry install
# poetry run python main.py --config-path config/app_config.yaml
```

### 2. The HPC Submission Logic (`cscs/`)

The submission process is designed to be robust and configurable, handling environments where the login node may be restricted.

#### The Two-Step Submission Process

1.  **`launch.sh` (The Launcher)**:
    - In some HPC environments, you cannot run complex scripts (like Python) directly on the login node.
    - `launch.sh` is a minimal bash script that you submit with `sbatch`. Its only job is to request a small amount of resources to start a container.
    - Inside the container, it executes the main submission script, `submit.py`.

2.  **`submit.py` (The Submitter)**:
    - This Python script is the brain of the submission process. It reads `config/hpc_config.yaml` to get all the SLURM parameters (like `--job-name`, `--time`, `--nodes`, etc.).
    - It dynamically builds an `sbatch` command and submits the *actual* job, which will run `run_on_node.sh`.
    - This approach avoids hardcoding SLURM options in shell scripts, making jobs easier to configure and manage.

3.  **`run_on_node.sh` (The Executor)**:
    - This is the script that SLURM executes on the compute node.
    - It sets up the environment inside the container (e.g., creating a virtual environment, installing dependencies from `local/pyproject.toml`).
    - Finally, it calls the core application: `python local/main.py` with the correct application config.

#### Configuration Files

- **`config/hpc_config.yaml`**: Controls the infrastructure. Here you define:
    - SLURM options (`account`, `time`, `nodes`, `gpus-per-node`, etc.).
    - Environment variables needed for the job.
    - The path to the container image to be used.
- **`../local/config/app_config.yaml`**: Controls the application logic. It is passed through all the submission layers to the final `main.py` script.

## How to Use This Template

To create a new job from this template:

1.  **Copy the `template` directory:**
    ```bash
    cp -r usability_setup/scripts/template/ usability_setup/scripts/my_new_job
    cd usability_setup/scripts/my_new_job
    ```

2.  **Configure the Application (`local/`):**
    - Modify `local/main.py` to implement your core logic.
    - Update `local/config/app_config.yaml` with the parameters your application needs.
    - Add Python dependencies to `local/pyproject.toml`.

3.  **Configure the HPC Environment (`cscs/`):**
    - **Edit `cscs/config/hpc_config.yaml`**:
        - **IMPORTANT**: Set your CSCS `account`.
        - Adjust `job-name`, `time`, `nodes`, `gpus-per-node`, and other SLURM parameters as needed for your job.
        - Specify the correct path to your container's `environment.toml` file under the `container` section.
    - **Edit `cscs/launch.sh`**:
        - **IMPORTANT**: Set your CSCS account in the `#SBATCH --account` directive. This is for the small *launcher* job.

4.  **Submit the Job:**
    - Navigate to the `cscs` directory of your new job:
        ```bash
        cd cscs
        ```
    - Submit the launcher script:
        ```bash
        sbatch launch.sh
        ```

    - You can pass arguments to `submit.py` through `launch.sh`. For example, to do a dry run without actually submitting:
        ```bash
        sbatch launch.sh --dry-run
        ```

## Benefits of this Structure

- **Decoupling**: Your Python code (`local`) doesn't need to know it's running on an HPC cluster.
- **Testability**: You can easily run and debug your core logic locally without dealing with SLURM.
- **Configuration over Code**: SLURM and application settings are managed in YAML files, not hardcoded in scripts. This makes it easy to change resources or parameters without editing the code.
- **Reproducibility**: Each job's configuration is self-contained, making it easier to track experiments and reproduce results.
