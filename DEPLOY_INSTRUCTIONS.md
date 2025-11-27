# Deploying to Hugging Face Spaces

## Step 1: Create a Hugging Face Account

Go to https://huggingface.co and sign up (free).

## Step 2: Create a New Space

1. Go to https://huggingface.co/new-space
2. Enter a name (e.g., "overdose-risk-assessment")
3. Select **Docker** as the SDK
4. Choose **Public** or **Private**
5. Click "Create Space"

## Step 3: Upload Your Files

You need to upload these files to your Space:

```
your-space/
├── Dockerfile
├── README.md
├── app.R
└── models/
    ├── RF_OD_slim.rds
    └── RF_FOD_slim.rds
```

### Option A: Upload via Web Interface

1. In your Space, click "Files" tab
2. Click "Add file" > "Upload files"
3. Upload Dockerfile, README.md, app.R
4. Create a "models" folder and upload your .rds files there

### Option B: Upload via Git (Recommended)

```bash
# Clone your space
git clone https://huggingface.co/spaces/YOUR_USERNAME/YOUR_SPACE_NAME
cd YOUR_SPACE_NAME

# Copy files
cp /path/to/Dockerfile .
cp /path/to/README.md .
cp /path/to/app.R .
mkdir -p models
cp /path/to/RF_OD_slim.rds models/
cp /path/to/RF_FOD_slim.rds models/

# For large files, install Git LFS first
git lfs install
git lfs track "*.rds"

# Commit and push
git add .
git commit -m "Initial deployment"
git push
```

## Step 4: Wait for Build

Hugging Face will automatically build your Docker container. This takes 5-10 minutes the first time.

Watch the build logs in the "Logs" tab of your Space.

## Step 5: Access Your App

Once built, your app will be available at:
```
https://huggingface.co/spaces/YOUR_USERNAME/YOUR_SPACE_NAME
```

## Troubleshooting

### Build fails with package errors
- Check the Dockerfile has all required packages
- Some R packages need system libraries (already included in our Dockerfile)

### App crashes on startup
- Check model file paths match what's in app.R
- Ensure .rds files were uploaded correctly (use Git LFS for large files)

### Out of memory (unlikely with HF)
- Hugging Face gives you 16GB RAM, but if needed, use the on-demand loading approach

## Updating Your App

Just push new commits to your Space repository:

```bash
git add .
git commit -m "Update app"
git push
```

Hugging Face will automatically rebuild and redeploy.
