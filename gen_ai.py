import time
from google import genai

# Make sure to configure your API key
# genai.configure(api_key="YOUR_API_KEY")

client = genai.Client()

print("Uploading file...")
# Step 1: Upload the file
# Correct
myfile = client.files.upload(file="./output-1.mp4")
print(f"Completed upload: {myfile.name}")

# Step 2: Wait for the file to be processed
while myfile.state.name == "PROCESSING":
    print("Waiting for processing...")
    # Sleep for a few seconds before checking again
    time.sleep(10)
    # Get the latest status of the file
    myfile = client.files.get(name=myfile.name)

# Check if the file processing failed
if myfile.state.name == "FAILED":
    raise ValueError(f"File processing failed: {myfile.state.name}")

print(f"File is now {myfile.state.name}.")

# Step 3: Now that the file is ACTIVE, generate the content
print("Generating content...")
response = client.models.generate_content(
    model="models/gemini-2.5-pro", # Note: The model name might be 1.5-flash
    contents=[myfile,
              "Summarize this video. Then give me all the details about the video in a table format. Give me the complete transcription along with what's done in the video. Provide my every detail about the video. So that I don't have to watch the video."],
)

print("\n--- Response ---")
print(response.text)
