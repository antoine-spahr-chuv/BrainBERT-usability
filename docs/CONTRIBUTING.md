# Contributing Guide

How to extend and maintain this project.

**Read [STANDARDS.md](STANDARDS.md) first** - It defines our coding principles.

---

## Table of Contents

- [Philosophy](#philosophy)
- [Architecture Overview](#architecture-overview)
- [Adding Components](#adding-components)
- [Modifying Containers](#modifying-containers)
- [Configuration Best Practices](#configuration-best-practices)
- [Code Style](#code-style)
- [Testing](#testing)
- [Documentation](#documentation)
- [Version Control](#version-control)

---

## Philosophy

This project follows three principles:

1. **Minimize cognitive load** - Simple, obvious code over clever solutions
2. **Separate concerns** - Container ≠ Code ≠ Config ≠ Data
3. **Boring technology** - Proven tools over bleeding edge

When in doubt, choose the simpler, more boring solution.

---

## Architecture Overview

### The Four Layers

```
┌─────────────────────────────────────────┐
│  CONFIGURATION (YAML)                   │
│  What to run, how, with what parameters │
└─────────────────┬───────────────────────┘
                  ▼
┌─────────────────────────────────────────┐
│  SCRIPTS (Executable tasks)             │
│  Orchestrate libraries, submit jobs     │
└─────────────────┬───────────────────────┘
                  ▼
┌─────────────────────────────────────────┐
│  LIBRARIES (Pure logic)                 │
│  Reusable, testable business logic      │
└─────────────────┬───────────────────────┘
                  ▼
┌─────────────────────────────────────────┐
│  CONTAINER (Stable environment)         │
│  OS, Python, CUDA, dependencies         │
└─────────────────────────────────────────┘
```

**Key insight:** Each layer changes at different frequencies:

- Configuration: Every run (minutes)
- Scripts: Every feature (days)
- Libraries: Every new capability (weeks)
- Container: Only when environment changes (months)

This separation enables fast iteration.

### Data Flow

```
User edits YAML
      ↓
submit.py reads YAML → builds sbatch command
      ↓
SLURM schedules job → allocates resources
      ↓
Compute node starts → loads container → mounts volumes
      ↓
main.py runs → imports libraries → processes data → saves results
      ↓
User checks logs and outputs
```

### Why This Works

**Container is "deep":**

- Simple interface (build.sh, environment.toml)
- Complex internals (CUDA, Python, libraries)
- Powerful functionality hidden behind simplicity

**Libraries are "pure":**

- No SLURM knowledge
- No hardcoded paths
- Accept config via arguments
- Testable in isolation

**Scripts are "complete":**

- Everything for one task in one directory
- Self-contained, easy to copy
- Clear entry points (submit.py, main.py)

**Configuration is "data-driven":**

- YAML controls behavior
- Add options without code changes
- Version-controlled experiments

---

## Adding Components

### Adding a New Library

Libraries contain reusable logic with no SLURM or path dependencies.

**1. Create package structure:**

```bash
cd libs
mkdir my_package
cd my_package
```

**2. Create `pyproject.toml`:**

```toml
[build-system]
requires = ['setuptools>=45', 'wheel']
build-backend = 'setuptools.build_meta'

[project]
name = 'my-package'
version = '0.1.0'
description = 'Brief description'
requires-python = '>=3.10'

dependencies = [
    'dependency1>=1.0.0',
]

[tool.setuptools.packages.find]
where = ['src']
```

**3. Create source structure:**

```bash
mkdir -p src/my_package
touch src/my_package/__init__.py
```

**4. Write your code in `src/my_package/`**

**5. Add README.md:**

- Purpose and use cases
- API reference
- Examples
- Design decisions

**6. Rebuild container:**

```bash
cd ../../container
./build.sh
```

**Library design checklist:**

- [ ] No SLURM imports
- [ ] No hardcoded paths
- [ ] Uses logging (not print)
- [ ] Config via function arguments
- [ ] Raises meaningful exceptions
- [ ] Has type hints
- [ ] Has docstrings
- [ ] Has README

### Adding a New Script

Scripts are complete workflows that use libraries.

**1. Copy existing script:**

```bash
cd scripts
cp -r run_inference my_new_script
cd my_new_script
```

**2. Customize `main.py`:**

- Load config with `argparse`
- Use logging
- Handle errors gracefully
- Save outputs

**3. Update `config/job_config.yaml`:**

- SLURM resources
- Environment variables
- Application parameters

**4. Test locally (if possible):**

```bash
python main.py --config config/job_config.yaml
```

**5. Test with SLURM:**

```bash
python submit.py --config config/job_config.yaml --dry-run
python submit.py --config config/job_config.yaml
```

**6. Update README.md:**

- Purpose
- Configuration options
- Example workflows
- Troubleshooting

**Script design checklist:**

- [ ] Accepts --config argument
- [ ] Uses logging (not print)
- [ ] Creates output directories
- [ ] Handles missing files gracefully
- [ ] Clear error messages with fixes
- [ ] Validates config before running
- [ ] Has complete README

---

## Modifying Containers

Only modify when changing the stable environment.

### Adding System Packages

Edit `container/Dockerfile`:

```dockerfile
RUN apt-get update && \
    apt-get install -y \
        existing-package \
        new-package \           # <-- Add here
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*
```

Rebuild: `cd container && ./build.sh`

### Adding Python Dependencies

Edit `container/Dockerfile`:

```dockerfile
RUN pip install --no-cache-dir \
    existing-package==1.0.0 \
    new-package==2.0.0        # <-- Add with version
```

**Always pin versions** for reproducibility.

Rebuild: `cd container && ./build.sh`

### Changing Base Image

Edit first line of `container/Dockerfile`:

```dockerfile
FROM nvcr.io/nvidia/pytorch:24.XX-py3  # Update version
```

See available versions: https://catalog.ngc.nvidia.com/orgs/nvidia/containers/pytorch

### Mounting Additional Directories

Edit `container/environment.toml`:

```toml
mounts = [
    "$SCRATCH:/scratch:rw",
    "/path/to/data:/data:ro",  # <-- Add here
]
```

No rebuild needed - takes effect immediately.

**Container modification checklist:**

- [ ] Only stable dependencies added
- [ ] Versions pinned
- [ ] Tested with existing scripts
- [ ] Documentation updated
- [ ] Committed Dockerfile changes

---

## Configuration Best Practices

### Naming Configs

Use descriptive names:

✅ Good:

```
config/baseline_gemma7b.yaml
config/experiment_temp_sensitivity_v1.yaml
config/production_20241016.yaml
```

❌ Bad:

```
config/test1.yaml
config/new.yaml
config/final_v2_really_final.yaml
```

### Documenting Configs

Always fill metadata:

```yaml
metadata:
  description: "Testing if quantization affects quality"
  baseline: "baseline_gemma7b.yaml"
  hypothesis: "8-bit maintains quality, reduces memory"
  created_by: "your-name"
  created_at: "2024-10-16"
  tags: ["quantization", "memory", "gemma"]
```

### Versioning Configs

Commit to Git with descriptive messages:

```bash
git add config/experiment_quantization_test.yaml
git commit -m "Add config for quantization quality test

Testing 8-bit vs 16-bit inference quality on Gemma-7B.
Hypothesis: 8-bit maintains >95% quality at 50% memory.
Baseline: config/baseline_gemma7b.yaml"
```

### One Config Per Experiment

```bash
# For each experiment:
cp config/baseline.yaml config/exp_2024_10_16_temp0.9.yaml
vim config/exp_2024_10_16_temp0.9.yaml  # Edit
python submit.py --config config/exp_2024_10_16_temp0.9.yaml
git add config/exp_2024_10_16_temp0.9.yaml
git commit -m "Add temp 0.9 sensitivity test"
```

Creates perfect audit trail.

---

## Code Style

### Python

Follow [STANDARDS.md](STANDARDS.md) principles, plus:

- Single quotes for strings
- Max line length: 120
- Use `list`, `dict`, `tuple` (not `List`, `Dict`, `Tuple`)
- Google-style docstrings
- Sort imports: stdlib, external, internal (blank lines between)
- Use pathlib for paths
- No spaces/tabs on empty lines

**Example:**

```python
"""Module for processing data."""

import logging
import os
from pathlib import Path

import torch
import yaml

from my_package import MyClass

logger = logging.getLogger(__name__)


def process_data(input_path: str, output_path: str) -> int:
    """Processes data from input to output.

    Args:
        input_path: Path to input file
        output_path: Path to output file

    Returns:
        Number of items processed

    Raises:
        FileNotFoundError: If input file doesn't exist
    """
    input_file = Path(input_path)
    if not input_file.exists():
        raise FileNotFoundError(f'Input not found: {input_path}')

    # Process logic here
    return count
```

### YAML

- 2-space indentation
- Comments for non-obvious settings
- Group related settings with blank lines

```yaml
# SLURM Configuration
slurm_options:
  account: "your-account"
  time: "00:15:00"

# Application Settings
app_config:
  model_name: "google/gemma-7b-it"
  temperature: 0.7
```

### Shell Scripts

- `#!/bin/bash` shebang
- Enable error checking: `set -e`, `set -u`
- Comment complex sections
- UPPERCASE variable names

```bash
#!/bin/bash
set -e
set -u

# Configuration
IMAGE_NAME="cscs-ml-pytorch"
IMAGE_TAG="24.01"

echo "Building ${IMAGE_NAME}:${IMAGE_TAG}..."
```

---

## Testing

### Library Testing

Test in isolation:

```python
# tests/test_my_package.py
import pytest
from my_package import MyClient

def test_initialization():
    client = MyClient(param='value')
    assert client.param == 'value'

def test_generation():
    client = MyClient(param='value')
    result = client.process('input')
    assert len(result) > 0
```

Run: `pytest libs/my_package/tests/`

### Script Testing

Test locally before SLURM:

```bash
# Set up mock environment
export SCRATCH=/tmp/scratch
mkdir -p /tmp/scratch/huggingface

# Run script
cd scripts/my_script
python main.py --config config/test_config.yaml
```

### Integration Testing

Submit minimal test job:

```yaml
slurm_options:
  time: "00:05:00"  # Short
  cpus-per-task: 32  # Few CPUs

app_config:
  max_new_tokens: 50  # Quick generation
```

---

## Documentation

### What to Document

Every component needs README:

**Libraries:**

- Purpose and use cases
- API reference with examples
- Design decisions

**Scripts:**

- Purpose
- Configuration options
- Example workflows
- Troubleshooting

**Container:**

- What's included
- How to customize
- When to rebuild

### Documentation Principles

1. **Purpose first** - Start with "What is this for?"
2. **Examples over explanations** - Show, don't tell
3. **Progressive disclosure** - Quick start, then deep dive
4. **Keep updated** - Docs that drift are worse than no docs

### Code Comments

Explain **why**, not **what**:

```python
# ❌ Bad
counter += 1  # Increment counter

# ✅ Good
# Skip BOS token as it's added automatically by tokenizer
tokens = tokens[1:]
```

---

## Version Control

### What to Commit

✅ Commit:

- All code (Python, shell)
- Configuration files (YAML)
- Documentation (README, guides)
- Container definitions (Dockerfile, .toml)
- `.gitignore`, `.gitkeep`

❌ Don't commit:

- Log files (`*.out`, `*.err`)
- Output files
- Model weights
- Data files
- Secrets/API keys
- Container images (`.sif`)

### Commit Messages

Be descriptive:

```bash
# ✅ Good
git commit -m "Add 8-bit quantization support to GemmaClient

Reduces memory usage by 50% with minimal quality loss.
Tested on Gemma-7B with MMLU benchmark."

# ❌ Bad
git commit -m "fix stuff"
```

### Branching

Use feature branches:

```bash
git checkout -b feature/add-llama-support
# Make changes
git commit -m "Add Llama model support"
git push origin feature/add-llama-support
# Create pull request
```

---

## Maintenance

### Updating Dependencies

When updating Python packages:

1. Edit `container/Dockerfile`
2. Test thoroughly
3. Update documentation if API changed
4. Rebuild container: `cd container && ./build.sh`
5. Run test jobs
6. Commit with explanation

```bash
git commit -m "Update transformers from 4.36.0 to 4.37.0

Performance improvements for Gemma inference.
Tested with existing configs - no breaking changes."
```

### Deprecating Features

If removing something:

1. Mark as deprecated (with warning)
2. Update documentation
3. Give users migration path
4. Wait reasonable time
5. Then remove

### Keeping Docs Updated

When you change code:

- Update relevant README
- Add/update examples
- Update troubleshooting if needed

---

## Code Review Checklist

Use when reviewing code (yours or others'):

### Standards Compliance

- [ ] Follows [STANDARDS.md](STANDARDS.md) principles
- [ ] Names are obvious (no abbreviations)
- [ ] Functions have ≤3-4 parameters
- [ ] No deep nesting
- [ ] Single responsibility per function
- [ ] No "clever" code
- [ ] Comments explain "why"

### Architecture Compliance

- [ ] Correct layer (container vs library vs script vs config)
- [ ] No layer violations (library importing SLURM, etc.)
- [ ] Dependencies explicit
- [ ] No hardcoded paths

### Quality

- [ ] Error messages are clear with fix suggestions
- [ ] Has type hints
- [ ] Has docstrings
- [ ] Has tests (if library)
- [ ] Has documentation

### Security

- [ ] No secrets in code
- [ ] No secrets in Git
- [ ] Sensitive files in .gitignore

---

## Getting Help

**Can't figure out where something goes?**

- Look at existing examples (`gemma_client/`, `run_inference/`)
- Ask: "Does this change frequently?" → Not in container
- Ask: "Is this reusable?" → Library vs script

**Not sure if design is good?**

- Read [STANDARDS.md](STANDARDS.md)
- Ask: "Can I explain this in 30 seconds?"
- Ask: "Would a junior understand this?"

**Breaking something?**

- Test locally first
- Use `--dry-run` with submit
- Start with minimal SLURM job

---

## Remember

> Debugging is twice as hard as writing code. Therefore, if you write the code as cleverly as possible, you are, by definition, not smart enough to debug it.
>
> _Brian Kernighan_

**Choose:**

- Simple over complex
- Boring over clever
- Obvious over smart

Future you (and your colleagues) will thank you.
