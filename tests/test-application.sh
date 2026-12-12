#!/bin/bash
set -e

echo "Checking Kubernetes nodes"
kubectl get nodes

echo "Checking deployments"
kubectl get deployments

echo "Checking pods"
kubectl get pods

echo "Checking services"
kubectl get services

echo "Checking persistent storage"
kubectl get pv,pvc

echo "Testing visitor counter"
curl -fsS http://localhost:30081
echo
curl -fsS http://localhost:30081
echo
curl -fsS http://localhost:30081
echo

echo "Checking sidecar logs"
kubectl logs deployment/course-project-nodejs -c log-sidecar --tail=5

echo "Checking Redis logs"
kubectl logs deployment/redis --tail=15

echo "Test script completed"
