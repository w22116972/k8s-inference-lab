{{- define "vllm-model.name" -}}
{{- required "model.servedName is required" .Values.model.servedName | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "vllm-model.labels" -}}
app.kubernetes.io/name: vllm
app.kubernetes.io/instance: {{ include "vllm-model.name" . }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version }}
k8s-inference-lab/model: {{ include "vllm-model.name" . }}
{{- end -}}

{{- define "vllm-model.selector" -}}
app.kubernetes.io/name: vllm
app.kubernetes.io/instance: {{ include "vllm-model.name" . }}
{{- end -}}
