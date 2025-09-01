#!/usr/bin/env bash
set -euo pipefail

# Configuration
readonly OUTPUT_DIR="out"
readonly OPENAPI_FILE="openapi-docs.yaml"

# Helper Functions
# ----------------

make_safe() {
  local input="$1"
  printf '%s' "$input" | sed -E 's/[^[:alnum:]._-]+/-/g; s/^-|-$//g'
}

get_path_name() {
  local path="$1"
  printf '%s' "$path" | sed -E 's/{[^}]+}/param/g; s|^/||; s|/|_|g'
}

create_directory() {
  local dir="$1"
  mkdir -p "$dir"
}

# OpenAPI Functions
# -----------------

extract_base_info() {
  local source="$1"
  local target="$2"

  cat > "$target" <<EOF
openapi: $(yq '.openapi' "$source")
info:
$(yq '.info' "$source" | sed 's/^/  /')
EOF
}

extract_single_operation() {
  local source="$1"
  local path="$2"
  local method="$3"
  local target="$4"

  # Extract the operation and format it properly
  cat > "$target" <<EOF
paths:
  $path:
    $method:
$(yq ".paths[\"$path\"].$method" "$source" | sed 's/^/      /')
EOF
}

extract_components() {
  local source="$1"
  local target="$2"

  if yq -e '.components' "$source" > /dev/null 2>&1; then
    echo "components:" > "$target"
    yq '.components' "$source" | sed 's/^/  /' >> "$target"
    return 0
  fi
  return 1
}

merge_yaml_files() {
  local output="$1"
  shift
  local files=("$@")

  # Start with the first file
  cp "${files[0]}" "$output"

  # Append the rest
  for ((i=1; i<${#files[@]}; i++)); do
    echo "" >> "$output"
    cat "${files[$i]}" >> "$output"
  done
}

create_redocly_config() {
  local config_file="$1"
  local root_file="$2"

  cat > "$config_file" <<EOF
apis:
  slice:
    root: $root_file
EOF
}

create_redocly_config_with_filter() {
  local config_file="$1"
  local root_file="$2"
  local tag="$3"

  cat > "$config_file" <<EOF
apis:
  slice:
    root: $root_file
    decorators:
      filter-in:
        property: tags
        value: ["$tag"]
        matchStrategy: any
EOF
}

bundle_with_redocly() {
  local output="$1"
  local fallback_source="$2"

  if npx @redocly/cli@latest bundle slice \
    -o "$output" \
    --remove-unused-components 2>/dev/null; then
    return 0
  else
    # Fallback: copy the source
    cp "$fallback_source" "$output"
    return 1
  fi
}

# Tag Processing Functions
# ------------------------

get_all_tags() {
  local source="$1"
  yq '.paths.*.*.tags[]' "$source" 2>/dev/null | sort -u
}

slice_by_tag() {
  local tag="$1"
  local safe_tag="$2"
  local output_dir="$3"

  echo "  Processing tag: $tag"

  create_directory "$output_dir"
  create_redocly_config_with_filter "redocly.yaml" "./$OPENAPI_FILE" "$tag"

  local output_file="$output_dir/${safe_tag}-all.yaml"
  bundle_with_redocly "$output_file" "$OPENAPI_FILE"

  echo "    Created: $output_file"
}

# Path Processing Functions
# -------------------------

get_all_paths() {
  local source="$1"
  yq '.paths | keys | .[]' "$source" 2>/dev/null
}

get_methods_for_path() {
  local source="$1"
  local path="$2"
  yq ".paths[\"$path\"] | keys | .[]" "$source" 2>/dev/null
}

is_http_method() {
  local method="$1"
  case "$method" in
    get|post|put|delete|patch|options|head) return 0 ;;
    *) return 1 ;;
  esac
}

get_tags_for_operation() {
  local source="$1"
  local path="$2"
  local method="$3"
  yq ".paths[\"$path\"].$method.tags[]?" "$source" 2>/dev/null || echo ""
}

slice_single_operation() {
  local path="$1"
  local method="$2"
  local tag="$3"
  local safe_tag="$4"
  local safe_path="$5"
  local output_dir="$6"

  create_directory "$output_dir/paths"

  local output_file="$output_dir/paths/${method}-${safe_path}.yaml"
  local temp_base="temp-base-$$.yaml"
  local temp_path="temp-path-$$.yaml"
  local temp_components="temp-components-$$.yaml"
  local temp_spec="temp-spec-$$.yaml"

  # Extract parts
  extract_base_info "$OPENAPI_FILE" "$temp_base"
  extract_single_operation "$OPENAPI_FILE" "$path" "$method" "$temp_path"

  # Build the spec
  if extract_components "$OPENAPI_FILE" "$temp_components"; then
    merge_yaml_files "$temp_spec" "$temp_base" "$temp_path" "$temp_components"
    rm -f "$temp_components"
  else
    merge_yaml_files "$temp_spec" "$temp_base" "$temp_path"
  fi

  # Bundle with Redocly
  create_redocly_config "redocly.yaml" "./$temp_spec"
  bundle_with_redocly "$output_file" "$temp_spec"

  echo "    Created: $output_file"

  # Cleanup
  rm -f "$temp_base" "$temp_path" "$temp_spec"
}

# Main Processing Functions
# -------------------------

process_all_tags() {
  echo "Slicing by tags..."

  get_all_tags "$OPENAPI_FILE" | while IFS= read -r tag; do
    [ -z "$tag" ] && continue

    local safe_tag=$(make_safe "$tag")
    local output_dir="$OUTPUT_DIR/by-tag/$safe_tag"

    slice_by_tag "$tag" "$safe_tag" "$output_dir"
  done
}

process_all_paths() {
  echo "Slicing by individual paths..."

  get_all_paths "$OPENAPI_FILE" | while IFS= read -r path; do
    [ -z "$path" ] && continue

    get_methods_for_path "$OPENAPI_FILE" "$path" | while IFS= read -r method; do
      [ -z "$method" ] && continue

      # Skip non-HTTP methods
      is_http_method "$method" || continue

      # Process each tag for this operation
      get_tags_for_operation "$OPENAPI_FILE" "$path" "$method" | while IFS= read -r tag; do
        [ -z "$tag" ] && continue

        local safe_tag=$(make_safe "$tag")
        local safe_path=$(get_path_name "$path")
        local output_dir="$OUTPUT_DIR/by-tag/$safe_tag"

        echo "  Processing: $method $path (tag: $tag)"
        slice_single_operation "$path" "$method" "$tag" "$safe_tag" "$safe_path" "$output_dir"
      done
    done
  done
}

cleanup() {
  rm -f redocly.yaml temp-*.yaml
}

# Main Execution
# --------------

main() {
  # Setup
  create_directory "$OUTPUT_DIR"

  # Ensure OpenAPI file exists
  if [ ! -f "$OPENAPI_FILE" ]; then
    echo "Error: $OPENAPI_FILE not found!"
    exit 1
  fi

  # Process
  process_all_tags
  process_all_paths

  # Cleanup
  cleanup

  # Summary
  echo ""
  echo "Done! Files organized in $OUTPUT_DIR/by-tag/<tag-name>/"
  echo "  - <tag-name>-all.yaml: All operations for that tag"
  echo "  - paths/: Individual path operations"
}

# Run main function
main "$@"