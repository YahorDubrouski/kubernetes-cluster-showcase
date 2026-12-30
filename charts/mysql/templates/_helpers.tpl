{{- define "mysql.labels" -}}
app: mysql
app.kubernetes.io/name: mysql
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: aidesk
{{- end }}

{{- define "mysql.selectorLabels" -}}
app: mysql
{{- end }}
