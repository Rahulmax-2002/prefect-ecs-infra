from prefect import flow, task

@task
def say_hello():
    print("Hello from Prefect ECS Worker!")

@flow(name="Sample ECS Test Flow")
def sample_flow():
    say_hello()

if __name__ == "__main__":
    sample_flow()
