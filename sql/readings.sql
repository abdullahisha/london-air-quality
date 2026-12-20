CREATE TABLE IF NOT EXISTS readings (
  site_code    VARCHAR,
  pollutant    VARCHAR,
  measured_at  TIMESTAMP,
  value        DOUBLE,
  PRIMARY KEY (site_code, pollutant, measured_at)
);

-- Pull out plain columns first, so each row no longer carries
-- its whole source file before the de-duplication step.
INSERT INTO readings
WITH flat AS (
  SELECT
    r.RawAQData."@SiteCode"      AS site_code,
    r.RawAQData."@SpeciesCode"   AS pollutant,
    CAST(d."@MeasurementDateGMT" AS TIMESTAMP) AS measured_at,
    CAST(d."@Value" AS DOUBLE)   AS value,
    r.filename                   AS filename
  FROM read_json('data/raw/readings/*.json', filename = true) AS r,
       unnest(r.RawAQData.Data) AS t(d)
  WHERE d."@Value" <> ''
)
SELECT site_code, pollutant, measured_at, value
FROM flat
QUALIFY ROW_NUMBER() OVER (
  PARTITION BY site_code, pollutant, measured_at
  ORDER BY filename DESC
) = 1
ON CONFLICT DO NOTHING;
