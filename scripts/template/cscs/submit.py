#!/usr/bin/env python3
"""Smart job submission script.

This script reads a YAML configuration file and dynamically constructs
and submits a SLURM batch job. It eliminates the need to maintain
hardcoded sbatch options in shell scripts.

Usage:
    python submit.py --config config/job_config.yaml
"""

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

import yaml


def load_config(config_path: str) -> dict:
    """Loads the job configuration from a YAML file.

    Args:
        config_path: Path to the configuration file

    Returns:
        Configuration dictionary

    Raises:
        FileNotFoundError: If config file doesn't exist
        yaml.YAMLError: If config file is invalid
    """
    config_file = Path(config_path)
    if not config_file.exists():
        raise FileNotFoundError(f'Configuration file not found: {config_path}')

    with open(config_file) as f:
        config = yaml.safe_load(f)

    return config


def build_sbatch_command(hpc_config: dict, app_config_path: str, host_submit_dir: str | None) -> list[str]:
    """Builds the sbatch command from configuration.

    Args:
        hpc_config: HPC configuration dictionary
        app_config_path: Absolute path to the app config file

    Returns:
        List of command arguments for subprocess
    """
    cmd = ['sbatch']

    # When submitting from within another Slurm job (like our launcher),
    # sbatch can inherit SLURM_* environment variables, which confuses the
    # scheduler. --export=NONE prevents this, ensuring a clean submission.
    cmd.append('--export=NONE')

    # Add SLURM options
    slurm_options = hpc_config.get('slurm_options', {})
    for key, value in slurm_options.items():
        # Convert underscores to hyphens for SLURM options
        option_name = key.replace('_', '-')
        cmd.append(f'--{option_name}={value}')

    # Export our own custom environment variables to the job
    env_vars = hpc_config.get('environment_variables', {})
    if env_vars:
        expanded_vars = []
        for key, value in env_vars.items():
            # Expand environment variables like $SCRATCH within the value string.
            # This is crucial because the sbatch --export flag does not expand them.
            expanded_value = os.path.expandvars(str(value))
            expanded_vars.append(f'{key}={expanded_value}')
        export_str = ','.join(expanded_vars)
        cmd.append(f'--export={export_str}')

    # The script to run
    cmd.append('run_on_node.sh')

    # Pass the app config path as an argument to the script
    cmd.append(app_config_path)

    # Get container environment file template path from config
    container_env_template = hpc_config.get('container', {}).get('environment_file')
    if not container_env_template:
        raise ValueError('container.environment_file not defined in HPC config')

    # Resolve environment variables (e.g., $SCRATCH) in the template and write
    # a temporary, resolved config file for this job submission.
    # Pyxis/srun does not expand variables in the environment file itself.
    template_path = Path(container_env_template)
    with template_path.open() as f:
        template_content = f.read()

    # Define a replacer function for re.sub that resolves env vars
    def resolve_env_var(match):
        var_name = match.group(2)
        # IMPORTANT: When running inside the launcher container, os.environ
        # will not have the host's variables. We must manually provide them.
        # This is a temporary workaround; a cleaner solution would be to
        # pass necessary host env vars into the launcher.
        value = os.environ.get(var_name)
        if value is None:
            raise ValueError(
                f"Environment variable '{var_name}' not found, "
                f"but is required by the template file: {template_path}"
            )
        return value

    # This regex finds all instances of $VAR or ${VAR}
    pattern = re.compile(r'\$(\{)?([a-zA-Z_]\w*)(?(1)\})')
    resolved_content = pattern.sub(resolve_env_var, template_content)

    # Create a temporary file in the logs/ directory. Using PID to avoid race conditions.
    # A standard tempfile is not used because this file must persist after the
    # submission script exits, so the SLURM job can read it later.
    resolved_edf_path = Path('logs') / f'resolved-env-{os.getpid()}.toml'
    with resolved_edf_path.open('w') as f:
        f.write(resolved_content)

    # Pass the absolute path to the resolved file as the second argument.
    # CRITICAL: This path must be valid on the HOST machine, not the container.
    container_env_host_path = str(resolved_edf_path.resolve())
    if host_submit_dir:
        # If run from the launcher, the resolved path is inside the container.
        # We need to construct the correct host path by joining the host
        # submission directory with the log file's name.
        log_filename = resolved_edf_path.name
        container_env_host_path = os.path.join(host_submit_dir, "logs", log_filename)
    cmd.append(container_env_host_path)

    return cmd


def prepare_environment(config: dict) -> dict:
    """Prepares environment variables for the job.

    Args:
        config: Configuration dictionary

    Returns:
        Dictionary of environment variables to set
    """
    # Start with the current environment
    env = os.environ.copy()

    # Add configured environment variables
    env_vars = config.get('environment_variables', {})
    for key, value in env_vars.items():
        # Expand shell variables like $SCRATCH
        expanded_value = os.path.expandvars(str(value))
        env[key] = expanded_value

    return env


def ensure_logs_directory():
    """Creates the logs directory if it doesn't exist."""
    logs_dir = Path('logs')
    logs_dir.mkdir(exist_ok=True)


def main():
    """Main execution function."""
    parser = argparse.ArgumentParser(
        description='Submit a SLURM job with configuration from YAML',
    )
    parser.add_argument(
        '--hpc-config',
        type=str,
        default='config/hpc_config.yaml',
        help='Path to HPC configuration file (for SLURM)',
    )
    parser.add_argument(
        '--app-config',
        type=str,
        default='../local/config/app_config.yaml',
        help='Path to application configuration file (for main.py)',
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='Print the command without submitting',
    )
    parser.add_argument(
        '--host-submit-dir',
        type=str,
        default=None,
        help='(Internal) Absolute path of the submission directory on the host machine. Used by the launcher.'
    )
    args = parser.parse_args()

    print('=' * 80)
    print('CSCS Job Submission Script')
    print('=' * 80)

    # Load configuration
    try:
        hpc_config = load_config(args.hpc_config)
        print(f'✓ Loaded HPC configuration from: {args.hpc_config}')
    except Exception as e:
        print(f'✗ Failed to load HPC configuration: {e}', file=sys.stderr)
        sys.exit(1)
    
    try:
        app_config = load_config(args.app_config)
        print(f'✓ Loaded application configuration from: {args.app_config}')
    except Exception as e:
        print(f'✗ Failed to load application configuration: {e}', file=sys.stderr)
        sys.exit(1)

    # If run from the launcher, all paths passed to the new sbatch job must be
    # absolute paths on the HOST machine.
    app_config_host_path = str(Path(args.app_config).resolve())
    host_submit_dir = args.host_submit_dir
    if host_submit_dir:
        if not Path(app_config_host_path).is_absolute():
             # Construct the correct host path if a relative one was given
            app_config_host_path = str(Path(host_submit_dir) / args.app_config)

    # If this script is run via the launcher, the log paths need to be
    # converted to absolute paths on the host so that Slurm can find them.
    if host_submit_dir:
        slurm_options = hpc_config.get('slurm_options', {})
        if 'output' in slurm_options:
            slurm_options['output'] = os.path.join(host_submit_dir, slurm_options['output'])
        if 'error' in slurm_options:
            slurm_options['error'] = os.path.join(host_submit_dir, slurm_options['error'])

    # Ensure logs directory exists
    ensure_logs_directory()

    # Build the sbatch command
    try:
        sbatch_cmd = build_sbatch_command(hpc_config, app_config_host_path, host_submit_dir)
        print(f'\n✓ Built sbatch command')
    except Exception as e:
        print(f'✗ Failed to build command: {e}', file=sys.stderr)
        sys.exit(1)

    # Prepare environment
    env = prepare_environment(hpc_config)

    # Display the command
    print('\nCommand to be executed:')
    print('-' * 80)
    print(' '.join(sbatch_cmd))
    print('-' * 80)

    # Display key configuration
    slurm_opts = hpc_config.get('slurm_options', {})
    print('\nKey Configuration:')
    print(f"  Job Name:     {slurm_opts.get('job-name', 'N/A')}")
    print(f"  Account:      {slurm_opts.get('account', 'N/A')}")
    print(f"  Time Limit:   {slurm_opts.get('time', 'N/A')}")
    print(f"  Nodes:        {slurm_opts.get('nodes', 'N/A')}")
    print(f"  CPUs/Task:    {slurm_opts.get('cpus-per-task', 'N/A')}")

    print(f"\nApplication:")
    print(f"  Model:        {app_config.get('model_name', 'N/A')}")
    print(f"  Max Tokens:   {app_config.get('max_new_tokens', 'N/A')}")

    # Dry run mode
    if args.dry_run:
        print('\n[DRY RUN] Would submit job with the above configuration.')
        print('Run without --dry-run to actually submit.')
        return

    # Submit the job
    print('\n' + '=' * 80)
    print('Submitting job...')
    print('=' * 80)

    try:
        result = subprocess.run(
            sbatch_cmd,
            env=env,
            capture_output=True,
            text=True,
            check=True,
        )

        print('\n✓ Job submitted successfully!')
        print(result.stdout)

        # Extract job ID if available
        if 'Submitted batch job' in result.stdout:
            job_id = result.stdout.split()[-1]
            print(f'\nJob ID: {job_id}')
            print(f'\nTo monitor your job:')
            print(f'  squeue --me')
            print(f'  tail -f logs/slurm-{slurm_opts.get("job-name", "job")}-{job_id}.out')

    except subprocess.CalledProcessError as e:
        print('\n✗ Job submission failed!', file=sys.stderr)
        print(f'Error: {e.stderr}', file=sys.stderr)
        sys.exit(1)
    except Exception as e:
        print(f'\n✗ Unexpected error: {e}', file=sys.stderr)
        sys.exit(1)


if __name__ == '__main__':
    main()

