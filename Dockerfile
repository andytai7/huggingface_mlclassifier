FROM rocker/shiny:4.3.1

# Install system dependencies
RUN apt-get update && apt-get install -y \
    libcurl4-openssl-dev \
    libssl-dev \
    libxml2-dev \
    && rm -rf /var/lib/apt/lists/*

# Install R packages
RUN R -e "install.packages(c('shiny', 'shinyWidgets', 'caret', 'ranger', 'dplyr'), repos='https://cloud.r-project.org/')"

# Create app directory
RUN mkdir -p /app/models

# Copy app files
COPY app.R /app/
COPY models/ /app/models/

# Set working directory
WORKDIR /app

# Expose port 7860 (Hugging Face default)
EXPOSE 7860

# Run the app
CMD ["R", "-e", "shiny::runApp('/app', host='0.0.0.0', port=7860)"]
