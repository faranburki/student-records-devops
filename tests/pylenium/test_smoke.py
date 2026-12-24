import os


def log_in(py):
    py.get("[name=username]").type(os.environ["ADMIN_USER"])
    py.get("[name=password]").type(os.environ["ADMIN_PASSWORD"])
    py.get("button[type=submit]").click()


def test_selenium_login_page_opens(py):
    assert py.should().have_title("Student Records")
    assert py.get("form.login h2").should().have_text("Log in")


def test_selenium_admin_can_log_in(py):
    log_in(py)
    assert py.get("form.add h2").should().have_text("Add a student")
    assert py.get("[data-testid=count]").should().be_visible()
