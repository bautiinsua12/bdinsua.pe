SELECT DISTINCT
dni,
id_parque AS linea
FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
ON a.user_pseudo_id = b.clientId_cookie
WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') >= '2024-01-01'
AND hostname = 'tienda.personal.com.ar' or hostname = 'market.personal.com.ar'
AND ep_page_location NOT LIKE '%/checkout/flow%'
AND ep_page_location NOT LIKE '%/checkout/portabilidad%'
AND ep_page_location NOT LIKE '%/flow/checkout%'
AND ep_page_location NOT LIKE '%/flow/portabilidad%'
AND ep_page_location NOT LIKE '%webview%'
AND ep_page_location NOT LIKE '%checkout/plan%'