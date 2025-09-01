# OpenAPI Slicer

A powerful tool for splitting large OpenAPI specifications into smaller, tag-based components. Perfect for organizing and managing complex API documentation.

## 🎯 Features

- **Tag-based slicing**: Automatically splits OpenAPI specs by tags
- **Path-level granularity**: Extracts individual API endpoints into separate files
- **Component optimization**: Removes unused components automatically
- **Flexible organization**: Creates a well-structured output directory hierarchy
- **Two slicing modes**: Simple tag-based or comprehensive path-based slicing

## 📋 Prerequisites

- **Bash** (4.0+)
- **Node.js** (14.0+)
- **yq** (v4) - YAML processor
- **Redocly CLI** - Installed automatically via npx

## 🚀 Quick Start

### Installation

1. Clone the repository:
```bash
git clone https://github.com/yourusername/open-api-slicer.git
cd open-api-slicer
```

2. Install yq if not already installed:
```bash
# macOS
brew install yq

# Linux
wget https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64 -O /usr/bin/yq
chmod +x /usr/bin/yq
```

### Usage

1. Place your OpenAPI specification file in the root directory and name it `openapi-docs.yaml`

2. Choose your slicing method:

#### Simple Tag-Based Slicing
```bash
./slice-per-tag.sh
```
This creates one file per tag containing all operations for that tag.

#### Comprehensive Path-Based Slicing
```bash
./slice-per-tag-path.sh
```
This creates:
- One consolidated file per tag with all operations
- Individual files for each path/method combination

### Output Structure

```
out/
└── by-tag/
    ├── users/
    │   ├── users-all.yaml          # All user-related operations
    │   └── paths/
    │       ├── get-users.yaml      # GET /users
    │       ├── post-users.yaml     # POST /users
    │       └── get-users_param.yaml # GET /users/{id}
    ├── products/
    │   ├── products-all.yaml       # All product-related operations
    │   └── paths/
    │       ├── get-products.yaml
    │       └── post-products.yaml
    └── ...
```

## 🛠️ Scripts

### `slice-per-tag.sh`
Simple script that creates one OpenAPI file per tag. Each file contains all operations tagged with that specific tag.

**Features:**
- Fast execution
- Minimal output structure
- Ideal for simple tag-based organization

### `slice-per-tag-path.sh`
Advanced script with comprehensive slicing capabilities.

**Features:**
- Creates consolidated files per tag
- Generates individual files for each endpoint
- Preserves OpenAPI structure and components
- Smart component usage detection
- Detailed operation-level organization

## ⚙️ Configuration

Both scripts use the following defaults:

| Variable | Default Value | Description |
|----------|--------------|-------------|
| `OPENAPI_FILE` | `openapi-docs.yaml` | Input OpenAPI specification |
| `OUTPUT_DIR` | `out` | Output directory for sliced files |

You can modify these directly in the scripts if needed.

## 📝 How It Works

1. **Tag Extraction**: Scans the OpenAPI spec for unique tags across all operations
2. **File Generation**: Creates directory structure based on tags
3. **Operation Filtering**: Uses Redocly CLI to filter operations by tag
4. **Component Optimization**: Automatically removes unused components from each slice
5. **Path Safety**: Converts tag names to filesystem-safe formats

## 🤝 Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

### Development Guidelines

- Maintain POSIX compliance where possible
- Add error handling for new features
- Update documentation for new functionality
- Test with various OpenAPI specifications

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 🐛 Troubleshooting

### Common Issues

**yq command not found**
- Ensure yq v4 is installed and in your PATH
- Check version: `yq --version`

**Permission denied**
- Make scripts executable: `chmod +x *.sh`

**No output generated**
- Verify `openapi-docs.yaml` exists in the root directory
- Check that your OpenAPI spec has properly tagged operations
- Ensure the spec is valid YAML

**Redocly CLI errors**
- The script will automatically install Redocly CLI via npx
- Ensure Node.js is installed and npx is available

## 🔗 Related Tools

- [Redocly CLI](https://redocly.com/docs/cli/)
- [yq](https://github.com/mikefarah/yq)
- [OpenAPI Specification](https://swagger.io/specification/)

## 📧 Support

For issues, questions, or suggestions, please open an issue on GitHub.