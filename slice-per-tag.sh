#!/usr/bin/env bash
set -euo pipefail

mkdir -p out

# yq v4: extract unique tags from every operation
yq '.paths.*.*.tags[]' openapi-docs.yaml | sort -u |
while IFS= read -r tag; do
  # make a filename-safe version of the tag
  safe_tag=$(printf '%s' "$tag" | sed -E 's/[^[:alnum:]._-]+/-/g; s/^-|-$//g')

  # generate a minimal redocly config for this tag
  cat > redocly.yaml <<EOF
apis:
  slice:
    root: ./openapi-docs.yaml
    decorators:
      filter-in:
        property: tags
        value: ["$tag"]
        matchStrategy: any
EOF

  npx @redocly/cli@latest bundle slice \
    -o "out/${safe_tag}.yaml" \
    --remove-unused-components
done