{{/*
Common labels for worker resources.
*/}}
{{- define "worker.labels" -}}
app: worker
app.kubernetes.io/name: worker
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: aidesk
{{- end }}

{{/*
Selector labels. Deployment must use the same set.
*/}}
{{- define "worker.selectorLabels" -}}
app: worker
{{- end }}
