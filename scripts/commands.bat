# deploy OpenShift Data Loader application
oc apply -f "infrastructure\k8s\sql\mysql-secret.yaml"
oc apply -f "infrastructure\k8s\sql\mysql-pvc.yaml"
oc apply -f "infrastructure\k8s\sql\mysql-deployment.yaml"
oc apply -f "infrastructure\k8s\sql\mysql-service.yaml"

# Wait for MySQL pod to be ready
Write-Output "Waiting for MySQL pod to be ready..."
oc wait --for=condition=ready pod -l app=mysql --timeout=300s

# Check MySQL pod status
Write-Output "Checking MySQL pod status..."
oc get pods -l app=mysql

# Check MySQL service
Write-Output "Checking MySQL service..."
oc get svc mysql

# Check persistent volume claim
Write-Output "Checking PVC status..."
oc get pvc mysql-pvc

# Get MySQL pod name
$mysqlPod = oc get pod -l app=mysql -o jsonpath='{.items[0].metadata.name}'

# Get MySQL password
$mysqlPass = oc get secret mysql-secret -o jsonpath='{.data.password}' | base64 --decode

# Test MySQL connection and verify database
Write-Output "Testing MySQL connection and verifying database..."
oc exec -it $mysqlPod -- mysql -u root -p$mysqlPass -e "SHOW DATABASES; SELECT VERSION();"

# Create and populate the database with test data
Write-Output "Creating and populating database with test data..."
oc exec -it $mysqlPod -- mysql -u root -p$mysqlPass -e "CREATE DATABASE IF NOT EXISTS testdb; USE testdb; CREATE TABLE IF NOT EXISTS data (id INT PRIMARY KEY, first_name VARCHAR(255) NOT NULL, last_name VARCHAR(255) NOT NULL); INSERT INTO data (id, first_name, last_name) VALUES (1, 'Alice', 'Smith'), (2, 'Bob', 'Johnson'), (3, 'Charlie', 'Brown'), (4, 'Diana', 'White'), (5, 'Ethan', 'Black'); SELECT * FROM data;"

@rem Check MySQL logs for any errors
Write-Output "Checking MySQL logs for errors..."
oc logs $mysqlPod --tail=20

@rem build and push Docker image
docker build -t open-shift-data-loader .
docker tag open-shift-data-loader benjyfeffer/open-shift-data-loader:latest
docker login
docker push benjyfeffer/open-shift-data-loader:latest

@rem deploy FastAPI application and expose a route to it
oc apply -f "infrastructure\k8s\fastapi\fastapi-deployment.yaml"
oc apply -f "infrastructure\k8s\fastapi\fastapi-service.yaml"
oc expose svc/fastapi-service --hostname=fastapi-benjypfeffer-dev.apps.cluster-xyz.com
