-- Each window ends on day. Only the window ending today can gain a daily hit.
CREATE TABLE activity_windows (
  day TEXT NOT NULL,
  fingerprint TEXT NOT NULL,
  daily INTEGER NOT NULL CHECK (daily IN (0, 1)),
  PRIMARY KEY (day, fingerprint)
) WITHOUT ROWID;

CREATE TABLE activity_totals (
  day TEXT PRIMARY KEY,
  dau INTEGER NOT NULL DEFAULT 0,
  wau INTEGER NOT NULL DEFAULT 0
);

CREATE TRIGGER activity_new_window AFTER INSERT ON activity_windows
BEGIN
  INSERT INTO activity_totals (day, dau, wau) VALUES (NEW.day, NEW.daily, 1)
  ON CONFLICT(day) DO UPDATE SET dau = dau + NEW.daily, wau = wau + 1;
END;

CREATE TRIGGER activity_return AFTER UPDATE OF daily ON activity_windows
WHEN OLD.daily = 0 AND NEW.daily = 1
BEGIN
  UPDATE activity_totals SET dau = dau + 1 WHERE day = NEW.day;
END;

CREATE TRIGGER activity_expire AFTER INSERT ON activity_totals
BEGIN
  DELETE FROM activity_windows WHERE day < date(NEW.day, '-6 days');
END;

-- Exclude future windows, which are still accumulating weekly counts.
CREATE VIEW hosted_activity AS
WITH RECURSIVE days(day) AS (
  SELECT date('now')
  UNION ALL
  SELECT date(day, '-1 day') FROM days
  WHERE day > date('now', '-29 days') AND day > (SELECT min(day) FROM activity_totals)
)
SELECT days.day AS utc_day, coalesce(dau, 0) AS dau, coalesce(wau, 0) AS wau
FROM days LEFT JOIN activity_totals USING(day);
