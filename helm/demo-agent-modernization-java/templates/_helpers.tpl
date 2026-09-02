{{- define "demo-agent-modernization-java.name" -}}
{{- .Chart.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "demo-agent-modernization-java.fullname" -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "demo-agent-modernization-java.labels" -}}
app.kubernetes.io/name: {{ include "demo-agent-modernization-java.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
{{- end -}}

{{- define "demo-agent-modernization-java.selectorLabels" -}}
app.kubernetes.io/name: {{ include "demo-agent-modernization-java.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}
