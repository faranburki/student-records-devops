FROM mcr.microsoft.com/playwright/python:v1.66.1-noble
WORKDIR /tests
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
CMD ["pytest", "-v", "-p", "no:cacheprovider", "--junitxml=/reports/playwright.xml"]
