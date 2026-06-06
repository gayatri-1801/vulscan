FROM python:3.9-slim

WORKDIR /dashboard

# Install required Python packages
RUN pip install --no-cache-dir flask requests

# Copy reporting files into the container
COPY . /dashboard

# Expose port for Flask
EXPOSE 5000

# Start Flask dashboard server
CMD ["python", "app.py"]
