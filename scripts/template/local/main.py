#!/usr/bin/env python3
"""Main template job script.

This script should represent how the job should be run locally. Regardless of the infrastructure used.
"""

import sys
import argparse
import logging
import os
from pathlib import Path
import shutil
from typing import Any, Callable, Sequence

import omegaconf

# TODO add other imports here

# ------------------------------------------------------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------------------------------------------------------

def run_some_task_for_job(
    arg1: Any,
    arg2: Any,
    ...
) -> Any:
    """TODOC"""
    # TODO: Implement the template job logic here

    return None

# ------------------------------------------------------------------------------------------------------------------
# Function
# ------------------------------------------------------------------------------------------------------------------

def run_template_job(
        *,
        config_path: Path,
) -> None:
    """TODOC"""
    # Load the run configuration
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s - %(name)s - %(levelname)s - %(message)s',
        handlers=[
            logging.StreamHandler(sys.stdout),
        ],
    )
    logger = logging.getLogger(__name__)

    # read config with OmegaConf
    config = omegaconf.OmegaConf.load(config_path)
    logger.info(f'Loaded configuration from {config_path}')
    logger.info(f'Configuration: {config}')

    # run the template job
    logger.info('Starting template job...')
    
    # TODO: Implement the template job logic here
    results = run_some_task_for_job(arg1=config.arg1, arg2=config.arg2, ...)
    
    logger.info('Finished running template job')


# ------------------------------------------------------------------------------------------------------------------
# Script (when run directly)
# ------------------------------------------------------------------------------------------------------------------

if __name__ == '__main__':
    parser = argparse.ArgumentParser(description="Run template job")
    parser.add_argument('--config-path', '-c', type=str, default=None, help="Path to the configuration file")
    
    args = parser.parse_args()
    config_path = args.config_path

    # Get the config path if not provided
    config_dir = Path(__file__).resolve().parent  # Script dir
    config_path = Path(config_path) if config_path is not None else config_dir / Path('config.yaml')
    
    run_template_job(config_path=config_path)
