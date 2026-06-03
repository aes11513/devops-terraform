import os
from fastapi import FastAPI

app = FastAPI(title="ecs-demo", version=os.environ.get("IMAGE_TAG", "dev"))


@app.get("/health")
def health():
    return {"ok": True, "version": app.version}


@app.get("/")
def root():
    return {"hello": "world", "running_on": "ecs-fargate"}
