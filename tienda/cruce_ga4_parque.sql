-- Cruce ANALYTICS - PARQUE: Los usuarios que se personalizaron, son clientes? que servicios tienen?

-- Declaramos los valores de las fechas a filtrar debajo en la tabla de ANALYTICS
DECLARE v_fecha_inicio STRING DEFAULT '20250601';
DECLARE v_fecha_fin STRING DEFAULT '20250601';


WITH

analytics AS( -- aca buscamos los dni hasheados de los usuarios personalizado
SELECT DISTINCT
PARSE_DATE("%Y%m%d", event_date) AS Fecha, -- Fecha del evento
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'dni') AS DNI_Hasheado,
(SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'tipo_usuario') AS Tipo_usuario_analytics
FROM `teco-prod-datalake-8f6a.analytics_330231068.events_*` 
WHERE _TABLE_SUFFIX BETWEEN v_fecha_inicio AND v_fecha_fin -- cambiar fecha DE PARTICION segun corresponda EN EL DECLARE arriba de todo
AND device.web_info.hostname = 'tienda.personal.com.ar'
AND event_name = 'impression'
AND (SELECT value.string_value FROM UNNEST(event_params) WHERE key = 'element') LIKE '%se actualizaron los precios para el dni%'
),

parque AS( -- aca buscamos los dni hasheados de los clientes y sus servicios
SELECT
TO_HEX(SHA256(per.PersonaDocumentoNumero))AS DNI_Hasheado, -- formula para hashear: TO_HEX(SHA256(dimension en string_value))
cte.ClienteSegmento1Nombre AS Segmento_cliente
FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta ON pa.CuentaFacturacionSK = cta.CuentaSK AND pa.FechaEntidad = cta.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte ON cta.ClienteSK = cte.ClienteSK AND cta.FechaEntidad = cte.FechaEntidad
LEFT JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per ON cte.PersonaSK = per.PersonaSK AND cte.FechaEntidad = per.FechaEntidad
WHERE pa.FechaEntidad = CURRENT_DATE()-1 -- estamos tomando los clientes del ultimo periodo disponible -> dia vencido | cambiar si corresponde
AND pa.ProductoAdquiridoMarcaParqueActivo IS TRUE
)

SELECT 
a.Fecha,
a.Tipo_usuario_analytics,
IF(b.DNI_Hasheado IS NOT NULL, TRUE, FALSE) AS Cliente,
IF(b.Segmento_cliente IS NULL, 'SIN SEGMENTO', b.Segmento_cliente) AS Segmento_cliente,
COUNT(DISTINCT(a.DNI_Hasheado)) AS Cantidad
FROM analytics a
LEFT JOIN parque b
ON a.DNI_Hasheado = b.DNI_Hasheado
GROUP BY ALL
ORDER BY Cantidad DESC

Si el que se personaliza, puede buscar mejor y también si puede comprar







SELECT  
      per.PersonaDocumentoNumero AS numero_documento, 
    FROM `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_parque` pa
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cuenta_m` cta ON pa.CuentaFacturacionSK = cta.CuentaSK AND pa.FechaEntidad = cta.FechaEntidad
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_cliente_m` cte ON cta.ClienteSK = cte.ClienteSK AND cta.FechaEntidad = cte.FechaEntidad
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.dm_persona_m` per ON cte.PersonaSK = per.PersonaSK AND cte.FechaEntidad = per.FechaEntidad
    INNER JOIN `teco-prod-edw-5e1b.ue4_prod_edw_pub_gcp.ft_convergencia` as ftc on (per.PersonaDocumentoNumero = ftc.persona_documento_numero AND per.PersonaGenero=ftc.persona_genero AND per.FechaEntidad=ftc.FechaEntidad)
    WHERE pa.FechaEntidad = v_periodo
    AND ((ftc.count_tv = 0 OR ftc.count_abono_flex = 0 OR ftc.count_combo = 0) AND ftc.segmento NOT LIKE "%TV%")
    AND (ftc.segmento LIKE "%MOVIL%" AND ftc.segmento LIKE "%INTERNET%")
    AND (cte.ClienteMarcaFraude is false AND per.PersonaMarcaFraude is false)
    GROUP BY ALL