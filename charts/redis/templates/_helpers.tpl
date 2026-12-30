{{- define "redis.labels" -}}
app: redis
app.kubernetes.io/name: redis
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: aidesk
{{- end }}

{{- define "redis.selectorLabels" -}}
app: redis
{{- end }}
