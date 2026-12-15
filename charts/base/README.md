# Base template (library chart `kalavai-base`)

Keeps common helm chart template scaffolding in one place:

- Hardware resources (`resources`)
- Node selection / affinity (`system.nodeSelectors`, `system.nodeSelectorsOps`)
- Pod anti-affinity, tolerations, env-from-secrets, core labels, priority class

Downstream [charts](../) can "inherit" these values, avoiding repeated code and helping declutter them. It also helps applications target subchart-only values and not system-wide ones (like resources, system definitions).

Files in this chart:

- `Chart.yaml` — `type: library`, never installed directly.
- `values.yaml` — defaults for `system.*`.
- `values.schema.json` — canonical schema for `system.*` (+ free-form `resources`). Copy the `system` block into child `values.schema.json` files (schemas cannot be inherited).
- `templates/_system.tpl` — helpers: `kalavai-base.jobName`, `kalavai-base.coreLabels`, `kalavai-base.affinity`, `kalavai-base.tolerations`, `kalavai-base.envFromSecrets`, `kalavai-base.priorityClassName`.
- `templates/_pod.tpl` — legacy `platform-lib.*` wrappers (kept for backwards compat).

## How to use in a new child chart

1. Add the dependency in child `Chart.yaml`. Prefer the published repo URL (this repo is released via chart-releaser to `https://kalavai-net.github.io/kalavai-templates/`, so `kalavai-base` resolves publicly once released). Use `file://` only for local iteration before the first release:

```yaml
# Recommended (public, works after `helm repo add` + release):
dependencies:
  - name: kalavai-base
    version: 0.1.0
    repository: https://kalavai-net.github.io/kalavai-templates/
```

```yaml
# Local dev alternative (no release needed):
dependencies:
  - name: kalavai-base
    version: 0.1.0
    repository: file://../base
```

Then run `helm repo add kalavai-templates https://kalavai-net.github.io/kalavai-templates/` (public URL only) and `helm dependency update ./charts/<mychart>`.

2. Allow system-wide values without redefining them. Helm does NOT inherit `values.schema.json`, so add a permissive `system` entry to the child `values.schema.json` (copy from `base/values.schema.json`, or at minimum):

```json
"system": { "type": "object", "additionalProperties": true }
```

Do NOT copy every `system.*` field by hand into each child `values.yaml` — only define chart-specific values there. `system.*` is supplied at deploy time (jobId, nodeSelectors, etc.) with defaults from base.

3. Replace boilerplate in `templates/*.yaml` with includes (pass root `.`):

```yaml
metadata:
  labels:
    {{ include "kalavai-base.coreLabels" . | nindent 4 }}
spec:
  {{ include "kalavai-base.priorityClassName" . | nindent 2 }}
  {{ include "kalavai-base.affinity" . | nindent 2 }}
  {{ include "kalavai-base.tolerations" . | nindent 2 }}
  containers:
    - name: app
      env:
        {{ include "kalavai-base.envFromSecrets" . | nindent 8 }}
```

Full pod example:

```yaml
spec:
  {{ include "kalavai-base.priorityClassName" . | nindent 2 }}
  {{ include "kalavai-base.affinity" . | nindent 2 }}
  {{ include "kalavai-base.tolerations" . | nindent 2 }}
```

Notes:

- `nodeSelectorsOps: OR` = one `nodeSelectorTerm` per key; `AND` (default) = single term with all keys.
- `system.jobId` defaults to `.Release.Name` via `kalavai-base.jobName`.
- Keep chart-specific knobs under a namespaced key (e.g. `postgres.*`, `mychart.*`); keep fleet-wide knobs under `system.*` / `resources.*`.

## Elements generalised

Pod affinity (`kalavai-base.affinity`):

```yaml
affinity:
        podAntiAffinity:
          preferredDuringSchedulingIgnoredDuringExecution:
          - weight: 100
            podAffinityTerm:
              labelSelector:
                matchExpressions:
                - key: kalavai.job.name
                  operator: In
                  values:
                  - {{ .Values.system.jobId | default .Release.Name }}
              topologyKey: "kubernetes.io/hostname"
      {{- if .Values.system.nodeSelectors }}
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
          {{- if eq .Values.system.nodeSelectorsOps "OR" }}
            {{ range $k, $v := .Values.system.nodeSelectors }}
            - matchExpressions:
              - key: {{$k}}
                operator: In
                values:
                {{- range $v }}
                - "{{ . }}"
                {{- end }}
            {{ end }}
          {{- else }}
            - matchExpressions:
            {{ range $k, $v := .Values.system.nodeSelectors }}
              {{ range $v }}
              - key: {{ $k }}
                operator: In
                values:
                - "{{ . }}"
              {{ end }}
            {{ end }}
          {{- end }}
      {{- end }}
```

Pod tolerations (`kalavai-base.tolerations`):

```yaml
tolerations:
      - key: "node.kubernetes.io/not-ready"
        operator: Exists
        effect: NoExecute
        tolerationSeconds: 10
      - key: "node.kubernetes.io/unreachable"
        operator: Exists
        effect: NoExecute
        tolerationSeconds: 10
      - key: "node.kubernetes.io/unknown"
        operator: Exists
        effect: NoExecute
        tolerationSeconds: 10
      - key: "node.kubernetes.io/memory-pressure"
        operator: Exists
        effect: NoSchedule
      - key: "node.kubernetes.io/disk-pressure"
        operator: Exists
        effect: NoSchedule
      - key: "node.kubernetes.io/pid-pressure"
        operator: Exists
        effect: NoSchedule
      - key: "node.kubernetes.io/network-unavailable"
        operator: Exists
        effect: NoSchedule
```

Pod environment variables from secrets (`kalavai-base.envFromSecrets`):

```yaml
{{- if .Values.system.envFromSecrets }}
        {{- range .Values.system.envFromSecrets }}
        - name: {{ . }}
          valueFrom:
            secretKeyRef:
              name: {{ . }}
              key: {{ . }}
        {{- end }}
        {{- end }}
```

Core labels (`kalavai-base.coreLabels`):

```yaml
kalavai.job.name: {{ .Values.system.jobId | default .Release.Name }}
```

Priority class definition (`kalavai-base.priorityClassName`):

```yaml
{{- if .Values.system.priorityClassName }}
      priorityClassName: {{ .Values.system.priorityClassName }}
      {{- end }}
```
