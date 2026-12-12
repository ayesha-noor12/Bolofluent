from fastapi import FastAPI

# Create the application object.
# Every endpoint we write gets attached to this "app".
app = FastAPI(
    title="Bolo Fluent API",
    description="Backend for the Bolo Fluent English learning app",
    version="0.1.0",
)


# A "decorator": it registers the function below as the handler
# for GET requests to the URL /health.
@app.get("/health")
def health():
    # We return a normal Python dictionary.
    # FastAPI converts it to JSON automatically: {"status": "ok"}
    return {"status": "ok"}


# A second endpoint to practise "path parameters".
# Whatever is written in place of {name} in the URL arrives in the variable name.
@app.get("/hello/{name}")
def say_hello(name: str):
    return {"message": f"Hello {name}, welcome to Bolo Fluent!"}