import os
import random
from pathlib import Path

import pytest
from playwright.sync_api import Page, expect, sync_playwright

BASE_URL = os.environ.get("BASE_URL", "http://localhost:8080")
REPORTS = Path(os.environ.get("REPORTS_DIR", "/reports"))


@pytest.fixture(scope="session")
def browser():
    with sync_playwright() as p:
        browser = p.chromium.launch()
        yield browser
        browser.close()


@pytest.fixture
def page(browser, request):
    context = browser.new_context(base_url=BASE_URL, viewport={"width": 1100, "height": 700})
    page = context.new_page()
    page.set_default_timeout(10_000)
    page.goto("/")
    yield page
    # Every test leaves a picture, so a failed run can be understood from the report.
    if not (REPORTS / f"{request.node.name}.png").exists():
        save_picture(page, request.node.name)
    context.close()


def save_picture(page: Page, name: str) -> None:
    REPORTS.mkdir(parents=True, exist_ok=True)
    page.screenshot(path=REPORTS / f"{name}.png")


def log_in(page: Page, password: str | None = None) -> None:
    page.get_by_label("Username").fill(os.environ["ADMIN_USER"])
    page.get_by_label("Password").fill(password or os.environ["ADMIN_PASSWORD"])
    page.get_by_role("button", name="Log in").click()


@pytest.fixture
def students_page(page):
    log_in(page)
    expect(page.get_by_role("heading", name="Add a student")).to_be_visible()
    return page


@pytest.fixture
def add_student(students_page, request):
    """Adds students during a test and deletes them afterwards."""
    added = []
    numbers = iter(random.sample(range(1000), 10))

    def add(name: str, department: str = "Computer Science", reg_no: str | None = None) -> str:
        reg_no = reg_no or f"FA23-BCS-{next(numbers):03d}"
        students_page.get_by_label("Registration no.").fill(reg_no)
        students_page.get_by_label("Full name").fill(name)
        students_page.get_by_label("Department").select_option(department)
        students_page.get_by_label("Semester").fill("7")
        students_page.get_by_role("button", name="Add student").click()
        added.append(reg_no)
        return reg_no

    yield add

    save_picture(students_page, request.node.name)
    for reg_no in set(added):
        delete = students_page.get_by_role("button", name=f"Delete {reg_no}")
        if delete.count():
            delete.click()
            expect(delete).to_have_count(0)
