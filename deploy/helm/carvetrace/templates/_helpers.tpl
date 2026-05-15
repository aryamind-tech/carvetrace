{{/*
Expand the name of the chart.
*/}}
{{- define "carvetrace.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "carvetrace.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "carvetrace.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | trunc 63 | trimSuffix "-" }}
app.kubernetes.io/name: {{ include "carvetrace.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app: {{ include "carvetrace.name" . }}
{{- end -}}

{{- define "carvetrace.selectorLabels" -}}
app.kubernetes.io/name: {{ include "carvetrace.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app: {{ include "carvetrace.name" . }}
{{- end -}}

{{- define "carvetrace.serviceAccountName" -}}
{{- if .Values.serviceAccount.create -}}
{{- default (include "carvetrace.fullname" .) .Values.serviceAccount.name -}}
{{- else -}}
{{- default "default" .Values.serviceAccount.name -}}
{{- end -}}
{{- end -}}
