DECLARE v_fecha_inicio STRING DEFAULT '20260701'; 
DECLARE v_fecha_fin STRING DEFAULT '20260701';

WITH 

killer AS (
  SELECT DISTINCT 
    DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
    user_pseudo_id,
    session_traffic_source_last_click.manual_campaign.source AS source,
    session_traffic_source_last_click.manual_campaign.medium AS medium,
    session_traffic_source_last_click.manual_campaign.campaign_name AS campaign,
    session_traffic_source_last_click.manual_campaign.content AS content
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20260701`
  WHERE device.web_info.hostname = 'market.personal.com.ar'
    AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
    AND session_traffic_source_last_click.manual_campaign.campaign_name LIKE '%killer_camiseta%' 
  GROUP BY ALL
),

checkout AS (
  SELECT DISTINCT
    DATE(TIMESTAMP_MICROS(event_timestamp), "America/Argentina/Buenos_Aires") AS fecha,
    user_pseudo_id,
  FROM `teco-prod-datalake-8f6a.analytics_330231068.events_20260701`
  WHERE device.web_info.hostname = 'market.personal.com.ar'
    AND (SELECT value.int_value FROM UNNEST(event_params) WHERE key = 'ga_session_id') IS NOT NULL
    AND event_name = 'begin_checkout'
  GROUP BY ALL
),

repo AS (
  SELECT DISTINCT
    dni,
    id_parque AS linea,
    clientId_cookie AS cookie
  FROM `teco-prod-edw-5e1b.ue4_digital_pub.ft_analytics_events` a
  INNER JOIN `telecom-bq.TEMP_Digital_e4.web_cookies_repositorio` b
    ON a.user_pseudo_id = b.clientId_cookie
  WHERE DATE(event_timestamp, 'America/Argentina/Buenos_Aires') >= '2026-04-01'
    AND hostname = 'market.personal.com.ar'
)

SELECT
  checkout.fecha,
  repo.dni,
  repo.linea,
  killer.content,
FROM checkout
INNER JOIN killer
  ON checkout.user_pseudo_id = killer.user_pseudo_id
INNER JOIN repo
  ON checkout.user_pseudo_id = repo.cookie