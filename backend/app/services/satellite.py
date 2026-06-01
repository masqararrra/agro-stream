import requests
import time
import datetime
import logging
from app.core.config import settings

logger = logging.getLogger(__name__)

class SentinelHubService:
    def __init__(self, client_id: str, client_secret: str = ""):
        self.client_id = client_id
        self.client_secret = client_secret
        self.access_token = None
        self.token_expires = 0

    def _get_token(self):
        if self.access_token and time.time() < self.token_expires:
            return self.access_token
        
        url = "https://services.sentinel-hub.com/auth/realms/main/protocol/openid-connect/token"
        data = {
            "grant_type": "client_credentials",
            "client_id": self.client_id,
            "client_secret": self.client_secret
        }
        try:
            resp = requests.post(url, data=data, timeout=10).json()
            self.access_token = resp.get("access_token")
            self.token_expires = time.time() + resp.get("expires_in", 3600) - 60
            if not self.access_token:
                logger.error(f"Sentinel Hub auth failed: {resp}")
            return self.access_token
        except Exception as e:
            logger.error(f"Sentinel Hub token error: {e}")
            return None

    def get_latest_ndvi(self, lat: float, lon: float) -> float | None:
        """
        Получает среднее NDVI за последние 30 дней через Statistical API.
        Облачность до 80% для максимального охвата.
        """
        token = self._get_token()
        if not token:
            logger.warning("Sentinel Hub: no auth token, NDVI unavailable")
            return None
        
        # BBox вокруг точки (~500м)
        offset = 0.005
        bbox = [lon - offset, lat - offset, lon + offset, lat + offset]
        
        url = "https://services.sentinel-hub.com/api/v1/statistics"
        headers = {"Authorization": f"Bearer {token}", "Content-Type": "application/json"}
        
        payload = {
            "input": {
                "bounds": {
                    "bbox": bbox,
                    "properties": {"crs": "http://www.opengis.net/def/crs/EPSG/0/4326"}
                },
                "data": [{
                    "type": "sentinel-2-l2a",
                    "dataFilter": {
                        "maxCloudCoverage": 80  # Расширяем до 80% для максимального охвата
                    }
                }]
            },
            "aggregation": {
                "timeRange": {
                    "from": (datetime.datetime.now(datetime.timezone.utc) - datetime.timedelta(days=480)).strftime("%Y-%m-%dT%H:%M:%SZ"),
                    "to": datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
                },
                "aggregationInterval": {"of": "P30D"},  # Агрегация по 30 дней (быстрее)
                "evalscript": """
                    //VERSION=3
                    function setup() {
                      return {
                        input: [{ bands: ["B04", "B08", "dataMask"] }],
                        output: [
                          { id: "default", bands: 1, sampleType: "FLOAT32" },
                          { id: "dataMask", bands: 1 }
                        ]
                      };
                    }
                    function evaluatePixel(samples) {
                      let ndvi = (samples.B08 - samples.B04) / (samples.B08 + samples.B04 + 0.0001);
                      return { default: [ndvi], dataMask: [samples.dataMask] };
                    }
                """
            }
        }
        
        try:
            resp = requests.post(url, headers=headers, json=payload, timeout=20)
            logger.info(f"Sentinel Hub response status: {resp.status_code}")
            
            if resp.status_code != 200:
                logger.error(f"Sentinel Hub error body: {resp.text[:300]}")
                return None
                
            data = resp.json()
            stats = data.get("data", [])
            logger.info(f"Sentinel Hub: got {len(stats)} time intervals")
            
            if not stats:
                logger.warning(f"Sentinel Hub: no data for lat={lat}, lon={lon}")
                return None
            
            # Берем последний интервал с валидными данными
            # Реальная структура: outputs.default.bands.B0.stats.mean
            for interval in reversed(stats):
                mean_val = (interval
                    .get("outputs", {})
                    .get("default", {})
                    .get("bands", {})
                    .get("B0", {})
                    .get("stats", {})
                    .get("mean"))
                if mean_val is not None:
                    ndvi = round(float(mean_val), 3)
                    logger.info(f"Sentinel Hub NDVI для ({lat},{lon}): {ndvi}")
                    return ndvi
            
            logger.warning("Sentinel Hub: all intervals have NaN NDVI")
            return None
            
        except Exception as e:
            logger.error(f"Sentinel Hub request error: {e}")
            return None
