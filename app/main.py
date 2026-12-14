"""API tiket gangguan jaringan kampus untuk praktikum DevOps Lab 6."""

from fastapi import FastAPI

app = FastAPI(title="Campus Helpdesk API", version="1.0.0")

# Contoh tiket gangguan jaringan untuk pengujian praktikum.
TIKET = [
    {
        "id": "INC-001",
        "lokasi": "Perpustakaan",
        "masalah": "Wi-Fi terhubung tetapi tidak dapat mengakses internet",
        "status": "Terbuka",
    },
    {
        "id": "INC-002",
        "lokasi": "Laboratorium TI",
        "masalah": "Komputer praktikum tidak memperoleh alamat IP",
        "status": "Diproses",
    },
]


@app.get("/healthz")
def healthz() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/incidents")
def incidents() -> dict:
    return {
        "nama": "I Made Dedy Wanditya",
        "nim": "42430042",
        "incidents": TIKET,
    }
