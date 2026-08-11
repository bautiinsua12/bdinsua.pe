

SELECT 
  PARSE_DATE("%Y%m%d", event_date) AS fecha,  
  user_pseudo_id,
  CONCAT(user_pseudo_id, "_", CAST((SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') AS STRING)) AS session_id,
  event_name,
  #aca pueden llamar a todos los parametros de eventos que necesiten
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') as element, 
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'component') as component,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'action') as action,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_reason') AS error_reason,
  (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'error_message') AS error_message,
  (SELECT value.string_value from unnest(event_params) where key = 'page_location') as page_location
FROM 'copiar id del dataset.events_*'
WHERE _TABLE_SUFFIX BETWEEN '20231001' AND '20231031'
WHERE event_name IN ('impression', 'form_interaction', 'ui_interaction', 'error_web')
and event_name in ('impression', 'form_interaction', 'ui_interaction','error_web')
AND (SELECT value.string_value from unnest(event_params) where key = 'page_location') like "%checkout%"
ORDER BY event_timestamp ASC
;







