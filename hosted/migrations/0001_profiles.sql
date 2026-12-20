CREATE TABLE IF NOT EXISTS profiles (
  install_hash TEXT PRIMARY KEY NOT NULL,
  manage_hash TEXT UNIQUE NOT NULL,
  encrypted_config TEXT NOT NULL,
  catalogs TEXT NOT NULL
);
