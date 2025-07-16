# EC-PeT Documentation

This directory contains the Sphinx documentation source files for EC-PeT.

## Building the Documentation

### Prerequisites

Install the required dependencies:

```bash
pip install -r requirements.txt
```

### Build Commands

**HTML Documentation:**
```bash
make html
```
Output will be in `../build/html/`

**PDF Documentation:**
```bash
make pdf
```
Output will be in `../build/pdf/ec-pet-{version}.pdf`

**Both formats:**
```bash
make all
```

**Clean build files:**
```bash
make clean
```

### Live Development

For development with auto-rebuild:
```bash
make livehtml
```

This will start a local server at http://localhost:8000 and automatically rebuild when files change.

### File Structure

```
docs/
├── conf.py                 # Sphinx configuration
├── index.rst              # Main documentation index
├── introduction.rst       # Introduction and history
├── installation.rst       # Installation instructions
├── quickstart.rst         # Quick start guide
├── workflow.rst           # Processing workflow
├── configuration.rst      # Configuration guide
├── methods.rst            # Methods and QC
├── output.rst             # Output files documentation
├── api.rst                # API reference
├── technical/
│   └── modules.rst        # Auto-generated module docs
├── bibliography.rst       # Bibliography
├── references.bib         # BibTeX references
├── _static/               # Static files (images, CSS)
├── _templates/            # Custom templates (optional)
├── Makefile              # Build configuration
├── requirements.txt      # Documentation dependencies
└── README.md            # This file
```

### Adding Content

1. **New sections**: Create new `.rst` files and add them to the `toctree` in `index.rst`
2. **Images**: Place in `_static/` directory and reference with `.. image:: _static/filename.png`
3. **Bibliography**: Add entries to `references.bib` and cite with `:cite:`key``
4. **API changes**: The module documentation is auto-generated from docstrings

### Customization

- **Theme settings**: Edit the `html_theme_options` in `conf.py`
- **Custom CSS**: Add files to `_static/` and reference in `conf.py`
- **Extensions**: Add Sphinx extensions to the `extensions` list in `conf.py`

### Troubleshooting

**Module import errors:**
- Ensure the `ecpet` package is installed or in the Python path
- Check the `sys.path.insert` line in `conf.py`

**Missing dependencies:**
```bash
pip install -r requirements.txt
```

**Build errors:**
- Check syntax in `.rst` files
- Verify image paths in `_static/`
- Ensure bibliography keys exist in `references.bib`

**PDF build issues:**
- Ensure LaTeX is installed on your system
- Check for special characters that might break LaTeX

### Version Information

The documentation version is automatically extracted from the `ecpet.__version__` attribute. Ensure this is properly set in your package's `__init__.py`.

### Deployment

The documentation can be deployed to various platforms:

- **GitHub Pages**: Use the `html` output
- **Read the Docs**: Connect your repository
- **Web server**: Upload the `html` directory

For automated deployment, customize the `deploy` target in the `Makefile`.
