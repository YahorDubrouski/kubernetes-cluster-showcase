{{/*
Common labels for API resources.
*/}}
{{- define "api.labels" -}}
app: api
app.kubernetes.io/name: api
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: aidesk
{{- end }}

{{/*
Selector labels. Deployment and Service must use the same set.
*/}}
{{- define "api.selectorLabels" -}}
app: api
{{- end }}

{{/*
Labels for the migrate Job. Must not use app: api, otherwise the API Service
selects migrate pods and HPA sees Job pods as API replicas.
*/}}
{{- define "api.migrateLabels" -}}
app: api-migrate
app.kubernetes.io/name: api-migrate
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/part-of: aidesk
{{- end }}
