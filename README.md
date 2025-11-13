# Usability Improved Job Setup

This directory contains a structured framework for creating, running, and managing jobs in a way that is both user-friendly and highly maintainable. The core philosophy is to decouple the application's scientific or business logic from the underlying infrastructure (e.g., a local machine vs. an HPC SLURM cluster).

This decoupling allows developers to write and test their code in a simple, local environment without worrying about the complexities of the target execution environment.

## Directory Structure

```
usability_setup/
├── container/       # Docker/Singularity container definitions for reproducible environments
├── docs/            # Detailed documentation, standards, and contribution guides
├── libs/            # Shared libraries that can be installed as editable packages
├── scripts/         # Contains the job scripts, organized by task
│   └── template/    # A template for creating a new, decoupled job
└── README.md        # This file
```

- **`container/`**: Holds `Dockerfile` and related files to build the containerized environment where jobs will run. This ensures that the environment is consistent and reproducible.
- **`docs/`**: A place for project documentation, such as coding standards (`STANDARDS.md`) and contribution guidelines (`CONTRIBUTING.md`).
- **`libs/`**: A directory for shared Python code. You can install packages from here in editable mode (`pip install -e .`) into your job's environment, which is useful for developing shared utilities.
- **`scripts/`**: This is where individual jobs are defined. Each subdirectory typically represents a specific task (e.g., `run_inference`, `preprocess_data`).

## The Decoupled Job Template

The `scripts/template/` directory is a crucial part of this setup. It provides a blueprint for creating new jobs that adhere to the decoupled design pattern.

For a detailed explanation of how the template works and how to use it, please refer to its dedicated README file:

**[Job Template README](./scripts/template/README.md)**

Following this template ensures that your jobs are:
-   **Easy to test locally**: Run your core logic without needing a cluster.
-   **Configurable**: Easily change resources (CPUs, GPUs, memory) and application parameters through YAML files.
-   **Maintainable**: Keep scientific code separate from infrastructure code.
-   **Reproducible**: A clear and version-controlled setup for every job.