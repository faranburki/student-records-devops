"""Pylenium is a small layer on top of Selenium. The browser itself runs in the
selenium/standalone-chromium container, reached through SELENIUM_URL."""

import os
from pathlib import Path

import pytest
from pylenium.config import DriverConfig, PyleniumConfig, ViewportConfig
from pylenium.driver import Pylenium

REPORTS = Path(os.environ.get("REPORTS_DIR", "/reports"))


@pytest.fixture
def py(request):
    config = PyleniumConfig(
        driver=DriverConfig(
            remote_url=os.environ["SELENIUM_URL"],
            options=["headless=new", "disable-dev-shm-usage"],
        ),
        viewport=ViewportConfig(maximize=False, width=1100, height=700),
    )
    driver = Pylenium(config)
    driver.init_webdriver()
    driver.visit(os.environ["BASE_URL"])
    yield driver
    REPORTS.mkdir(parents=True, exist_ok=True)
    driver.webdriver.save_screenshot(str(REPORTS / f"{request.node.name}.png"))
    driver.quit()
