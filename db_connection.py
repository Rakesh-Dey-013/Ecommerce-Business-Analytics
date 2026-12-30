from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

connection_url = URL.create(
    "mssql+pyodbc",
    host="RAKESH",
    database="E-Commerce_SQL_Assgnment",
    query={
        "driver": "ODBC Driver 17 for SQL Server",
        "trusted_connection": "yes",
    },
)
engine = create_engine(connection_url)

def test_connection():
    try:
        with engine.connect() as connection:
            connection.execute(text("SELECT 1"))
        print("SQL Server Database Connected Successfully!")
    except Exception as error:
        print("Database Connection Failed:", error)

# test_connection()