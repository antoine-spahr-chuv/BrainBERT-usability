# Container Definition

This directory defines the runtime environment for all jobs in this project.

## Files

- **`Dockerfile`**: Defines the container image with all system and Python dependencies.
- **`environment.toml`**: The template file that tells the CSCS Container Engine how to run the container (mounts, settings).
- **`build.sh`**: The core script that builds the image and saves it to scratch. **Do not run this directly.**
- **`submit_build.sh`**: The SLURM submission script used to run the build process on a compute node. **This is the script you should run.**

## Quick Start: Building the Container

Building the container must be done on a compute node to avoid permissions and filesystem issues on the login nodes. The process involves a one-time setup and then running a submission script.

### Step 1: One-Time Podman Configuration (First Time Only)

The CSCS environment requires Podman to use the `/dev/shm` filesystem for its internal storage, as this is the only filesystem that fully supports the features needed for container builds.

Run this command once from a login node to create the necessary configuration file:

```bash
mkdir -p ~/.config/containers && \
echo '[storage]
driver = "overlay"
runroot = "/dev/shm/$USER/runroot"
graphroot = "/dev/shm/$USER/root"
' > ~/.config/containers/storage.conf
```

You only need to do this once per account.

### Step 2: Submit the Build Job

From the `container/` directory, submit the build job using `sbatch`:

```bash
cd container
sbatch submit_build.sh
```

This will submit a job that runs the `./build.sh` script on a compute node. The build process will take a few minutes. You can monitor its progress with `squeue --me` and view the output in the log files created in the `container/logs/` directory.

Upon successful completion, the script automatically updates the main `environment.toml` to reference the newly built container image archive on `$SCRATCH`.

### Step 3: Test the Container Interactively

To get an interactive shell inside the container, you must first create a temporary, resolved environment file that has the `$SCRATCH` variable replaced with its full path. The `srun` command cannot expand this variable on its own in an interactive session.

**1. Create the Resolved Environment File:**

From your project's root directory, run this `sed` command:

```bash
sed "s|\\$SCRATCH|$SCRATCH|g" container/environment.toml > /tmp/interactive_env.toml
```

**2. Launch the Interactive Session:**

Now, use that temporary file with `srun`. You may also need `salloc` first to get a node allocation.

```bash
# Get a node allocation (optional, but recommended for longer sessions)
salloc --account=<YOUR_ACCOUNT> --nodes=1 --time=00:30:00

# Run the interactive session using the resolved file
srun --pty --environment=/tmp/interactive_env.toml bash
```

## What Goes in the Container?

The container provides a stable, reproducible environment for your code. It includes the core tools and system libraries needed to run your workflows.

### Included in the Image (via `Dockerfile`)

✅ **Core Tools**
- **Poetry**: For managing Python packages.
- **SOPS**: For managing encrypted secrets.

✅ **System libraries** - CUDA, compilers, `git`, `wget`, etc.
✅ **Python runtime** - A specific Python version (e.g., 3.12).
✅ **Core ML Libraries** - Pre-compiled, GPU-enabled libraries like PyTorch that are tightly coupled to the system environment.

### Installed at Runtime (via `run_on_node.sh`)

✅ **High-Level Python Packages** - `transformers`, `pandas`, `wandb`, etc. These are managed in each script's `pyproject.toml` and installed into a temporary virtual environment at the start of a job.
✅ **Your local, editable packages** - From `libs/`, which are also managed in `pyproject.toml`.

### Mounted at Runtime (via `environment.toml`)

✅ **Your code** - Python scripts that you edit frequently
✅ **Data** - Datasets, which are large and change independently
✅ **Models** - Pretrained weights
✅ **Outputs** - Results, logs, checkpoints
✅ **Configs** - YAML files for different experiments

## Customization

### Adding System Packages

Edit `Dockerfile` and add to the `apt-get install` section:

```dockerfile
RUN apt-get update && \
    apt-get install -y \
        git \
        wget \
        vim \              # <-- Add your package here
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*
```

Then rebuild the container by running `sbatch submit_build.sh`.

### Adding Python Packages

Adding a high-level Python package does **not** require a container rebuild. Dependencies are managed on a per-script basis.

To add a package to a script, edit the `pyproject.toml` in that script's `local` directory. For example, to add `wandb` to the inference script:

Edit `scripts/run_inference/local/pyproject.toml`:
```toml
[tool.poetry.dependencies]
python = ">=3.12"
# ... existing dependencies
wandb = "^0.17.0"
```

The package will be installed automatically by the `run_on_node.sh` script the next time you run a job.

### Adding Core, System-Level Libraries (e.g., PyTorch)

If you need to change a fundamental, pre-compiled library like PyTorch or the CUDA version, you must edit the `Dockerfile` and rebuild the container. This should be a rare event.

Example: Changing the base image in the `Dockerfile`.
```dockerfile
# FROM nvcr.io/nvidia/pytorch:25.06-py3  (Old)
FROM nvcr.io/nvidia/pytorch:25.07-py3  # (New)
```

Then, rebuild the container by running `sbatch submit_build.sh`.

### Mounting Additional Directories

Edit `environment.toml` and add to the `mounts` array:

```toml
mounts = [
    "$SCRATCH:/scratch:rw",
    "$SCRATCH/huggingface:/root/.cache/huggingface:rw",
    "/path/to/shared/data:/data:ro",  # <-- Add your mount here
]
```

No rebuild needed - changes take effect immediately.

## Troubleshooting

### Build fails with "no space left on device"

This happens when Podman tries to use your quota-limited home directory for storage.
**Solution**: Ensure you have created the `~/.config/containers/storage.conf` file as described in the Quick Start. This directs Podman to use the large `/dev/shm` temporary filesystem instead.

### Build fails with "operation not permitted" or "lsetxattr" errors

This happens when Podman tries to use storage features that are not supported by the `$SCRATCH` (Lustre) filesystem.
**Solution**: This is also solved by creating the `~/.config/containers/storage.conf` file, which tells Podman to use the fully compatible `/dev/shm` filesystem for its storage backend.

### Container can't see my files

Check that the paths in `environment.toml` mounts are correct. Note that the submission script automatically resolves variables like `$SCRATCH` before the job runs.

### Permission denied errors

Set `runAsUser = true` in `environment.toml` to run as your user instead of root.

## Evolution of the Build Process (Why is it so complex?)

*(The final build process was established on October 21, 2025 after extensive troubleshooting.)*

The journey to the current build process involved overcoming several HPC-specific challenges. This section documents why the simple approach didn't work and why the final solution is the correct one for this environment.

1.  **Initial Approach**: A simple `./build.sh` script was run directly on the **login node**. This failed because Podman's default storage is in the user's home directory, which has a small storage quota.
    -   *Error*: `no space left on device`.

2.  **Second Approach**: The script was modified to tell Podman to use the `$SCRATCH` filesystem for its storage. This solved the space issue but created a new problem. The `$SCRATCH` filesystem (Lustre) does not support certain low-level features ("extended attributes") that Podman's default `overlay` storage driver requires.
    -   *Error*: `lsetxattr: operation not supported`.

3.  **Third Approach**: The script was further modified to force Podman to use the `vfs` storage driver, which is more compatible but less efficient. This still failed with subtle permission errors.
    -   *Error*: `chtimes: operation not permitted`.
    -   *Reason*: The login node environment is highly restrictive. Heavy, complex tasks like container builds should not be run there.

4.  **Final Solution**: The official CSCS documentation provided the correct, robust solution, which involves two key parts:
    -   **Configure Podman Globally**: A one-time setup of `~/.config/containers/storage.conf` tells Podman to use the `/dev/shm` filesystem for its storage backend. This in-memory filesystem is fully compatible with all of Podman's features.
    -   **Build on a Compute Node**: The build process is wrapped in a SLURM script (`submit_build.sh`) and submitted with `sbatch`. This runs the build on a compute node, which has a more permissive environment designed for such tasks.

This final approach is the standard best practice for building containers in a secure and complex HPC environment like CSCS.

