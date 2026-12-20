CREATE TABLE diagnostic_keys (
  day TEXT NOT NULL, metric TEXT NOT NULL, fingerprint TEXT NOT NULL, daily INTEGER NOT NULL,
  PRIMARY KEY(day, metric, fingerprint)
) WITHOUT ROWID;

CREATE TABLE diagnostic_profiles (
  day TEXT NOT NULL, metric TEXT NOT NULL, dau INTEGER DEFAULT 0, wau INTEGER DEFAULT 0,
  PRIMARY KEY(day, metric)
) WITHOUT ROWID;

CREATE TRIGGER diagnostic_new AFTER INSERT ON diagnostic_keys BEGIN
  INSERT INTO diagnostic_profiles(day, metric, dau, wau) VALUES(NEW.day, NEW.metric, NEW.daily, 1)
  ON CONFLICT(day, metric) DO UPDATE SET dau = dau + NEW.daily, wau = wau + 1;
END;
CREATE TRIGGER diagnostic_return AFTER UPDATE OF daily ON diagnostic_keys
WHEN OLD.daily = 0 AND NEW.daily = 1 BEGIN
  UPDATE diagnostic_profiles SET dau = dau + 1 WHERE day = NEW.day AND metric = NEW.metric;
END;

CREATE TABLE diagnostic_requests (
  day TEXT NOT NULL, route TEXT NOT NULL, status INTEGER NOT NULL, outcome TEXT NOT NULL,
  hits INTEGER NOT NULL, upstream_errors INTEGER NOT NULL, elapsed_ms INTEGER NOT NULL,
  slow INTEGER NOT NULL, max_ms INTEGER NOT NULL,
  PRIMARY KEY(day, route, status, outcome)
) WITHOUT ROWID;

CREATE TRIGGER diagnostic_expire AFTER INSERT ON diagnostic_requests BEGIN
  DELETE FROM diagnostic_keys WHERE day < NEW.day;
  DELETE FROM diagnostic_requests WHERE day < date(NEW.day, '-29 days');
  DELETE FROM diagnostic_profiles WHERE day < date(NEW.day, '-29 days');
END;

CREATE VIEW hosted_diagnostics AS
SELECT day, route, status, outcome, hits, upstream_errors, slow,
       round(1.0 * elapsed_ms / hits) AS avg_ms, max_ms
FROM diagnostic_requests;

CREATE VIEW hosted_usage AS
SELECT day, max(CASE WHEN metric='stream' THEN dau ELSE 0 END) AS stream_dau,
       max(CASE WHEN metric='stream' THEN wau ELSE 0 END) AS stream_wau,
       max(CASE WHEN metric='error' THEN dau ELSE 0 END) AS affected_dau,
       max(CASE WHEN metric='error' THEN wau ELSE 0 END) AS affected_wau
FROM diagnostic_profiles WHERE day <= date('now') GROUP BY day;
