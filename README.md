# Improving Scalability and Load Balancing of a Containerized Cloud Application

## Vision
This project demonstrates a two-component containerized application using Infrastructure as Code principles.

### Architecture

![Architecture Diagram](docs/architecture.png)

### Components

Component 1: Web Application (Node.js)
- Handles HTTP requests from users.
- Displays the current visitor count.
- Increments the visitor count on each request.

Component 2: Redis
- Stores the visitor counter.
- Updates the count when requested by the web application.
- Communicates with the web application using TCP.

### Communication Flow

Browser -> HTTP -> Web App
Web App -> TCP (Redis protocol) -> Redis
Redis -> Web Application -> Browser


## Proposal

This project will use lightweight container images for deployment.

- Web Application Base Image: `node:18-alpine`
- Redis Base Image: `redis:7-alpine`

The final deployment was deployed on a FABRIC Kubernetes cluster to demonstrate containerization, scalability, and load balancing.
## Build Process

I created a Dockerfile inside the app folder to containerize my Node.js application.
Here is what each line does:

- FROM node:18-alpine
    I chose this base image because it is a smaller version of Node.js, which makes the container lighter and faster to run.

- WORKDIR /app
    This sets the working directory inside the container so all commands run in the app folder.

- COPY package*.json ./
    This copies the package files first so Docker can cache the dependencies and not reinstall them every time.

- RUN npm install
    This installs all the dependencies needed for the app like express and redis.

- COPY . .
  This copies the rest of the application code into the container.

- EXPOSE 3000
  This tells Docker that the app will run on port 3000.

- CMD ["node", "app.js"]
    This starts the Node.js application when the container runs.
I used docker-compose to build and run both the web container and the Redis container together.

## Networking

The containers communicate using Docker's default bridge network.
When I run docker-compose, Docker automatically puts both containers on the same network and assigns them IP addresses.
Instead of using IP addresses directly, I used the name "redis" in my code to connect to the Redis container. Docker automatically translates this name to the correct IP address.
This makes it easier because I don't have to worry about IPs changing.

The communication works like this:
1. The browser sends a request to the web container
2. The web container connects to Redis using TCP on port 6379
3. Redis updates the visitor count and sends it back.

This setup allows the containers to talk to each other internally without exposing Redis to the outside.

### System Overview

This project implements a cloud-native two-tier application using Docker containers.
The system consists of a Node.js web server and a Redis database that work together to maintain a visitor count.
When a user accesses the application, the web server increments a counter stored in Redis and displays the updated value.

### System Design

The architecture follows a simple client-server model:
- Client sends HTTP request to the Node.js container
- Node.js container communicates with Redis container
- Redis stores the visitor count

This separation of services demonstrates a real-world microservice pattern.

### Deployment Process

The system is deployed using Docker Compose.

Steps:
1. Build the Node.js container using the Dockerfile
2. Pull the Redis image from Docker Hub
3. Start both containers using:
   docker compose up --build

Docker Compose automatically creates a network and connects the services.

### Key Features

- Multi-container architecture
- Custom Dockerfile for Node.js application
- Redis integration for persistent counting
- Container networking using service names
- Graceful handling of Redis connection issues

### Challenges and Solutions 

**Challenge:** Redis may not be ready when the web server starts
**Solution:** Used Docker Compose networking and service name resolution

### Future Improvements

- Add a frontend UI
- Implement authentication
- Deploy using CI/CD pipeline
- Add container security features (non-root user, resource limits)

## Milestone 2 — Kubernetes Core Implementation

### Overview

For Milestone 2, I moved my Node.js visitor counter application from Docker Compose to a Kubernetes cluster running on FABRIC. The goal was to improve scalability and reliability by using Kubernetes Deployments, Services, and multiple application replicas.

### Kubernetes Architecture

The application uses three main components:

- **Nginx:** Receives incoming HTTP requests and forwards them to the Node.js Service.
- **Node.js:** Runs three replicas of my visitor counter application.
- **Redis:** Stores the visitor count shared by all three Node.js replicas.

I used ClusterIP Services for internal communication and a NodePort Service to expose Nginx on port 30081.

### Deployment Instructions

The Kubernetes configuration files are organized into three folders: `configmaps/`, `deployments/`, and `services/`.

To deploy the application, run these commands from the project directory on a machine configured to access the Kubernetes cluster:

```bash
kubectl apply -f configmaps/
kubectl apply -f deployments/
kubectl apply -f services/
```

To verify the deployment:

```bash
kubectl get deploy,pods,svc
```

### Accessing the Application

The application can be accessed through the Nginx NodePort Service on port 30081.

For testing from FABRIC node1, I used:

```bash
curl http://192.168.1.1:30081
```

The application returned the visitor count, which increased with each request.

### Scaling Test

I tested scaling by increasing the Node.js Deployment from three replicas to five.

```bash
kubectl scale deployment course-project-nodejs --replicas=5
kubectl get pods -l app=course-project-nodejs
```

All five Pods reached `2/2 Running`. After testing, I scaled the Deployment back to three replicas.

### Self-Healing Test

I manually deleted one Node.js Pod to test Kubernetes self-healing. Kubernetes automatically created a replacement Pod, and the Deployment returned to three running replicas.

### Multi-Container Pod

Each Node.js Pod contains two containers: the Node.js application and a BusyBox logging sidecar.

The sidecar prints a status message every ten seconds. I added it to demonstrate how multiple containers can run together inside the same Pod. It currently provides basic status logging rather than collecting application access logs.

### Persistence

During Milestone 2, Redis used temporary storage through an `emptyDir` volume. This was replaced with persistent storage in Milestone 3.

### Milestone 2 Results

I successfully deployed the application on Kubernetes, tested communication between Nginx, Node.js, and Redis, scaled the application from three to five replicas, verified automatic Pod replacement, and confirmed that the sidecar generated logs.

## Milestone 3 - Persistence, Reliability, and Final Testing
In this milestone, I enhanced the reliability and persistence of the Kubernetes application by adding persistence, health checks, resource constraints, and an end-to-end test script.

The implementation builds upon the three-node FABRIC Kubernetes architecture implemented during Milestone 2. Additional functional testing was conducted in a local Kubernetes environment.

### Persistent Storage
The temporary emptyDir storage for Redis was replaced with a PersistentVolumeClaim (PVC) that asks for 1 GiB of storage from the hostpath storage class.

Redis uses the Append Only File (AOF) persistence to store database operations on disk. The volume is mounted on `/data` inside the Redis pod.

The details of the storage are:

- Capacity: 1 GiB
- Access mode: ReadWriteOnce
- Storage class: hostpath
- PVC: redis-pvc
- Mount path: /data
- Append-only persistence: enabled
- Append fsync policy: always

The PersistentVolume is automatically created by Kubernetes once the PVC is created.

### Final Kubernetes Architecture

The third and final application consists of the following three major parts:

- Nginx: Performs reverse proxying and serves as the entry point.
- Node.js: Executes three replicated application Pods, which process HTTP requests.
- Redis: Is used as a shared database with persistent storage.

Each Node.js Pod consists of the application Pod and the BusyBox sidecar for logging purposes.

The flow of the request looks like this:

**Client → Nginx NodePort → Node.js ClusterIP Service → Node.js Pod → Redis ClusterIP Service → Redis → Persistent Storage**

Nginx routes the requests to the Node.js service, which distributes the connections among the available application replicas.

### Final Deployment Instructions

The configuration files for the Kubernetes setup are found in the following folders:

- configmaps/ – Nginx configuration
- deployments/ – Nginx, Node.js and Redis deployments
- services/ – Kubernetes services
- storage/ – PersistentVolumeClaim configuration
- tests/ – End-to-end test script

To set up your application using FABRIC, use the following set of commands:

```bash
kubectl apply -f storage/
kubectl apply -f configmaps/
kubectl apply -f services/
kubectl apply -f deployments/
```

Verify your application setup using the following commands:

```bash
kubectl get nodes
kubectl get deployments
kubectl get pods
kubectl get services
kubectl get pv,pvc
```

To start the application, use the following command:

curl http://localhost:30081

The application will return the number of visitors.

### Health and Readiness Probes

TCP readiness and liveness probes were set up for the Node.js application on port 3000.

Readiness probe will verify that the application is ready to handle requests. In case of unresponsiveness to the TCP checks, liveness probe will allow Kubernetes to restart the container.

TCP probes were chosen instead of HTTP probes, as visiting the counter endpoint would add unnecessary visits to the visitor number.

They confirm that the application port is accepting connections, but do not test the connectivity to Redis directly.

### Resource Management

CPU and memory requests and limits have been set for the Node.js application and BusyBox sidecar container:

| Container | CPU Requests | CPU Limits | Memory Requests | Memory Limits |
|---|---:|---:|---:|---:|
| Node.js | 100m | 500m | 128Mi | 256Mi |
| BusyBox Sidecar | 10m | 50m | 16Mi | 32Mi |

This is to facilitate scheduling by Kubernetes using the resource requests and limits.

These values were selected for this demo and not through performance testing.

### Persistence Testing
Redis Persistence was tested by increasing the number of visitors to five and deleting the Redis Pod manually.

Kubernetes created a new Redis Pod. After the application recovered, an HTTP request displayed the visitor count as six.

Logs for Redis confirmed that it had been loaded from the append-only file.

This proved that the visitor count was retained even after deleting the Redis Pod and creating a new one.

### Horizontal Scaling Testing

I increased the number of replicas for the Node.js Deployment to five using:

kubectl scale deployment course-project-nodejs --replicas=5

All five replicas were up and running, and there were two containers in each Pod. The application was working fine, and the visitor number increased from seven to eight.

After the scaling and self-healing operations, I set the replicas back to three for the Deployment:

kubectl scale deployment course-project-nodejs --replicas=3

### Self-Healing Testing

I manually removed one of the five Node.js Pods, and Kubernetes generated another Pod to bring back the Deployment back to five replicas.

After the generation of the new Pod, the visitor count increased from eight to nine.

It proved that Kubernetes can automatically replace a Pod and recover the application.

### Operational Logging

The status message for the BusyBox sidecar is generated every ten seconds.

To see the logs generated by the sidecar, execute:

kubectl logs deployment/course-project-nodejs -c log-sidecar --tail=5

To see the logs of the Redis pod, execute:

kubectl logs deployment/redis --tail=15

The logs for the Redis service indicated that the data persisted using the append-only file.

### End-to-End Testing Script

Shell script was made by me to make tests of applications easier.

Start it with:
```bash
bash tests/test-application.sh
```

It will test nodes, Deployments, Pods, Services, storage, responses, and containers logs of Kubernetes.

In tests, three HTTP requests made sequential visitor counts equal to 10, 11, and 12.

### Full Application Redeployment

I tried to test the recreatability of the app by removing and then applying all three Deployments of Kubernetes:

```bash
kubectl delete -f deployments/
kubectl apply -f deployments/
```

I left the PersistentVolumeClaim unchanged. Once all the Deployments came back up, the next HTTP request displayed 13 visitors. This proved that my database held on to its data despite the removal and recreation of Deployments.

Do not remove the PersistentVolumeClaim if you still need the stored visitor count. The reclaim policy for the storage class is Delete.

### Final Testing Results

The following table summarizes the results of the final application testing conducted using Kubernetes.

| Test | Observed Result | Status |
|---|---|---|
| Application Deployment | All five application Pods running | Passed |
| Redis Persistence | Visitor count increased from 5 to 6 after Redis Pod recreation | Passed |
| Rolling Update | All three updated Node.js replicas became available | Passed |
| Horizontal Scaling | Node.js replicas increased from 3 to 5 | Passed |
| Self-Healing | Deleted Node.js Pod was automatically replaced | Passed |
| Scale Down | Node.js replicas decreased from 5 to 3 | Passed |
| Sidecar Logging | Status messages generated every 10 seconds | Passed |
| End-to-End Testing | Consecutive visitor counts of 10, 11, and 12 | Passed |
| Full Application Redeployment | Visitor count increased from 12 to 13 | Passed |

Tests for all nine functions were successful. It can be seen from the results that the app provides scalability, automatic Pod replacement, persistence, logging, and Deployments repeatability.

The app successfully passed the test, but the Node.js container experienced one-time restart while Redis was being replaced and during the deployment of the app. Traffic and latency were not measured.

### Security Considerations

The application has a single external access point: the Nginx NodePort service. Node.js and Redis exchange data internally using ClusterIP services.

Authentication and authorization are not included at this time.

Future improvements will include:

- Implementing authentication and authorization.
- Using HTTPS through Nginx.
- Using Kubernetes NetworkPolicies.
- Keeping database credentials in Kubernetes Secrets.
- Using least privilege RBAC permissions.
- Using non-root users in containers.


### Limitations

Some limitations of the final application are as follows:

- Redis works with just one replica, making it a single point of failure.
- Node.js containers had to be restarted during the process of replacing the Redis and the re-deployment of the application.
- Persistent storage needs adjustment to operate in a distributed environment like FABRIC.
- Fault tolerance across multiple nodes was not checked in the final test.
- The side car only records general status information, not user access logs.
- Throughput, latencies, and the traffic division among replicas were not measured.
- Scaling based on the usage of resources automatically is not implemented yet.

### Conclusion

This project was able to demonstrate how an application can be containerized and made scalable using Kubernetes. I have made use of Deployments, Services, persistent storage, health checks, resource management, and logging to make the original Docker-compose application more stable and manageable.

The final tests have been able to prove that this application can indeed scale, has Pod replacement, database persistence, and is able to re-deploy successfully. This proves the usefulness of Kubernetes in managing cloud-native applications.
