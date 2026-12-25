{{/* kalavai-base system helpers. All take the root context (pass `.`). */}}

{{- define "kalavai-base.jobName" -}}
{{- $sys := .Values.system | default dict -}}
{{ $sys.jobId | default .Release.Name }}
{{- end -}}

{{- define "kalavai-base.coreLabels" -}}
kalavai.job.name: {{ include "kalavai-base.jobName" . }}
{{- end -}}

{{- define "kalavai-base.priorityClassName" -}}
{{- $sys := .Values.system | default dict -}}
{{- if $sys.priorityClassName }}
priorityClassName: {{ $sys.priorityClassName }}
{{- end }}
{{- end -}}

{{- define "kalavai-base.runtimeClassName" -}}
{{- $res := .Values.resources | default dict -}}
{{- if eq $res.backend "cuda" }}
runtimeClassName: nvidia
{{- end }}
{{- end -}}

{{- define "kalavai-base.affinity" -}}
{{- $sys := .Values.system | default dict -}}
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
            - {{ include "kalavai-base.jobName" . }}
        topologyKey: "kubernetes.io/hostname"
{{- if $sys.nodeSelectors }}
  nodeAffinity:
    requiredDuringSchedulingIgnoredDuringExecution:
      nodeSelectorTerms:
    {{- if eq ($sys.nodeSelectorsOps | default "AND") "OR" }}
      {{ range $k, $v := $sys.nodeSelectors }}
      - matchExpressions:
        - key: {{ $k }}
          operator: In
          values:
          {{- range $v }}
          - "{{ . }}"
          {{- end }}
      {{ end }}
    {{- else }}
      - matchExpressions:
        {{ range $k, $v := $sys.nodeSelectors }}
          {{ range $v }}
        - key: {{ $k }}
          operator: In
          values:
          - "{{ . }}"
          {{ end }}
        {{ end }}
    {{- end }}
{{- end }}
{{- end -}}

{{- define "kalavai-base.tolerations" -}}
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
{{- end -}}

{{- define "kalavai-base.envFromSecrets" -}}
{{- $sys := .Values.system | default dict -}}
{{- if $sys.envFromSecrets }}
  {{- range $k, $v := $sys.envFromSecrets }}
- name: {{ $v }}
  valueFrom:
    secretKeyRef:
      name: {{ $k }}
      key: {{ $v }}
  {{- end }}
{{- end }}
{{- end -}}

{{- define "kalavai-base.gpuResources" -}}
{{- $res := .Values.resources | default dict -}}
{{- if and $res.backend $res.gpus }}
{{- if eq $res.backend "cuda" }}
nvidia.com/gpu: {{ $res.gpus }}
{{- else if eq $res.backend "rocm" }}
amd.com/gpu: {{ $res.gpus }}
{{- else }}
{{- end }}
{{- end }}
{{- end }}

{{- define "kalavai-base.gpuMemory" -}}
{{- $res := .Values.resources | default dict -}}
{{- if $res.workerGpuMemory }}
nvidia.com/gpumem: {{ mul (int .Values.resources.workerGpuMemory) 1000 }}
{{- end }}
{{- end }}

{{- define "kalavai-base.cpuResources" -}}
{{- $res := .Values.resources | default dict -}}
{{- if $res.cpus }}
cpu: {{ $res.cpus }}
{{- end }}
{{- end }}

{{- define "kalavai-base.memoryResources" -}}
{{- $res := .Values.resources | default dict -}}
{{- if $res.memory }}
memory: {{ $res.memory }}Gi
{{- end }}
{{- end }}

{{- define "kalavai-base.ephemeralMemoryResources" -}}
{{- $res := .Values.resources | default dict -}}
{{- if $res.workingMemory }}
ephemeral-storage: {{ $res.workingMemory }}Gi
{{- end }}
{{- end }}
