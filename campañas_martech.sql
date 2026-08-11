
-----------------------------------------------------------------------------------------
-- Campañas SMS Y PUSCH MARKETPLACE
-----------------------------------------------------------------------------------------

SELECT 
  DATE(TIMESTAMP_TRUNC(creacion_fecha, DAY, 'America/Argentina/Buenos_Aires')) as periodo_dia,
  campaign_name,
  journey_activity_name,
  journey_name,
  canal,
  COUNT(DISTINCT(engagement_id)) AS q_total,
  COUNT(DISTINCT(IF(undelivered_flg = true, engagement_id, null))) AS q_noenviados,
  COUNT(DISTINCT(IF(bounce_flg = true, engagement_id, null))) AS q_rebotados,
  COUNT(DISTINCT(IF(open_flg = true, engagement_id, null))) AS q_abiertos,
  COUNT(DISTINCT(IF(click_flg = true, engagement_id, null))) AS q_clickeados,
FROM `teco-prod-edw-5e1b.ue4_martech_pub.ft_engagement` 
WHERE 
  TIMESTAMP_TRUNC(creacion_fecha, DAY) >= TIMESTAMP("2026-02-10")
  AND campaign_name like "%MARKETPLACE%"
GROUP BY ALL
;


-----------------------------------------------------------------------------------------
-- Campañas MAIL MARKETPLACE
-----------------------------------------------------------------------------------------


SELECT 
  DATE(_fechaCreacion) as fecha, 
  DATE(sent_fecha) as fecha_envio, 
  campaign_name,
  marketing_program,
  marketing_strategy,
  canal,
  COUNT(DISTINCT(customer_id)) AS q_total,
  COUNT(DISTINCT(IF(sent_flg = true, customer_id, null))) AS q_enviados,
  COUNT(DISTINCT(IF(skipped_flg = true, customer_id, null))) AS q_omitidos,
  COUNT(DISTINCT(IF(open_flg = true, customer_id, null))) AS q_abiertos,
  COUNT(DISTINCT(IF(click_flg = true, customer_id, null))) AS q_clicks,
  COUNT(DISTINCT(IF(bounce_flg = true, customer_id, null))) AS q_rebotados,
FROM `teco-prod-edw-5e1b.ue4_martech_pub.ft_contactacion_rsys` 
WHERE marketing_strategy = 'MARKETPLACE'
AND _fechaCreacion >= TIMESTAMP('2026-03-01')
group by all
order by DATE(_fechaCreacion) DESC

