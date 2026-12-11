"""Read-only SAM.gov Contract Opportunities API client scaffold.

Set SAM_GOV_API_KEY in the process environment. Never commit credentials.
Official API documentation: https://open.gsa.gov/api/get-opportunities-public-api/
This is a research/opportunity discovery adapter, not a bid submission client.
"""
from __future__ import annotations
import os
import requests
from typing import Any

BASE_URL = "https://api.sam.gov/opportunities/v2/search"


class SamGovClient:
    def __init__(self, api_key: str | None = None, timeout: int = 30):
        self.api_key = api_key or os.environ.get("SAM_GOV_API_KEY")
        if not self.api_key:
            raise RuntimeError("SAM_GOV_API_KEY is not configured")
        self.timeout = timeout

    def search(self, *, keyword: str, posted_from: str, posted_to: str,
               limit: int = 25, offset: int = 0) -> dict[str, Any]:
        """Search notices using documented API parameters; date format MM/dd/yyyy."""
        if not keyword.strip():
            raise ValueError("keyword must be non-empty")
        if not (1 <= limit <= 1000):
            raise ValueError("limit must be between 1 and 1000")
        params = {
            "api_key": self.api_key,
            "keyword": keyword,
            "postedFrom": posted_from,
            "postedTo": posted_to,
            "limit": limit,
            "offset": offset,
        }
        response = requests.get(BASE_URL, params=params, timeout=self.timeout)
        response.raise_for_status()
        payload = response.json()
        if not isinstance(payload, dict):
            raise ValueError("Unexpected SAM.gov response shape")
        return payload


if __name__ == "__main__":
    # Safe smoke usage: no credentials printed, no bid submissions.
    client = SamGovClient()
    results = client.search(
        keyword="formal verification",
        posted_from="11/01/2026",
        posted_to="12/11/2026",
        limit=10,
    )
    print("SAM.gov response received; top-level keys:", sorted(results.keys()))
