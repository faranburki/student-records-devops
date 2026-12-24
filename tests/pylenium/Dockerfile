FROM python:3.13-slim
WORKDIR /tests
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .
CMD ["pytest", "-v", "-p", "no:cacheprovider", "--junitxml=/reports/selenium.xml"]
