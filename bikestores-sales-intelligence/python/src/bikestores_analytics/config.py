"""Environment-based SQL Server configuration without embedded credentials."""

from __future__ import annotations

import os
from dataclasses import dataclass
from urllib.parse import quote_plus


@dataclass(frozen=True)
class DatabaseConfig:
    server: str
    port: int
    database: str
    username: str
    password: str
    driver: str = "ODBC Driver 18 for SQL Server"
    trust_server_certificate: str = "yes"

    @classmethod
    def from_env(cls) -> "DatabaseConfig":
        required = ["DB_SERVER", "DB_DATABASE", "DB_USERNAME", "DB_PASSWORD"]
        missing = [name for name in required if not os.getenv(name)]
        if missing:
            raise ValueError(f"Missing database environment variables: {', '.join(missing)}")

        return cls(
            server=os.environ["DB_SERVER"],
            port=int(os.getenv("DB_PORT", "1433")),
            database=os.environ["DB_DATABASE"],
            username=os.environ["DB_USERNAME"],
            password=os.environ["DB_PASSWORD"],
            driver=os.getenv("DB_DRIVER", "ODBC Driver 18 for SQL Server"),
            trust_server_certificate=os.getenv("DB_TRUST_SERVER_CERTIFICATE", "yes"),
        )

    def sqlalchemy_url(self) -> str:
        odbc = (
            f"DRIVER={{{self.driver}}};"
            f"SERVER={self.server},{self.port};"
            f"DATABASE={self.database};"
            f"UID={self.username};PWD={self.password};"
            "Encrypt=yes;"
            f"TrustServerCertificate={self.trust_server_certificate};"
        )
        return f"mssql+pyodbc:///?odbc_connect={quote_plus(odbc)}"
