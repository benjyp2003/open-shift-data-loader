@echo off
echo ========================================
echo Fix Pending MySQL Pod (Free Trial Version)
echo ========================================

echo.
echo "Attempting to fix pending MySQL pod for OpenShift free trial..."

echo.
echo 1. Deleting existing resources to start fresh...
oc delete deployment mysql --ignore-not-found=true
oc delete pvc mysql-pv-claim --ignore-not-found=true
oc delete pv --field-selector=claimRef.name=mysql-pv-claim --ignore-not-found=true

echo.
echo 2. Creating a minimal PVC with ephemeral storage (free trial compatible)...
echo "Creating PVC YAML file..."

echo apiVersion: v1 > mysql-pvc-minimal.yaml
echo kind: PersistentVolumeClaim >> mysql-pvc-minimal.yaml
echo metadata: >> mysql-pvc-minimal.yaml
echo   name: mysql-pv-claim >> mysql-pvc-minimal.yaml
echo spec: >> mysql-pvc-minimal.yaml
echo   accessModes: >> mysql-pvc-minimal.yaml
echo     - ReadWriteOnce >> mysql-pvc-minimal.yaml
echo   resources: >> mysql-pvc-minimal.yaml
echo     requests: >> mysql-pvc-minimal.yaml
echo       storage: 100Mi >> mysql-pvc-minimal.yaml

echo.
echo "Applying the PVC..."
oc apply -f mysql-pvc-minimal.yaml

echo.
echo 3. Waiting for PVC to be bound...
timeout /t 30 /nobreak >nul
oc get pvc mysql-pv-claim

echo.
echo 4. Creating a minimal MySQL deployment (free trial compatible)...
echo "Creating deployment YAML file..."

echo apiVersion: apps/v1 > mysql-deployment-minimal.yaml
echo kind: Deployment >> mysql-deployment-minimal.yaml
echo metadata: >> mysql-deployment-minimal.yaml
echo   name: mysql >> mysql-deployment-minimal.yaml
echo spec: >> mysql-deployment-minimal.yaml
echo   selector: >> mysql-deployment-minimal.yaml
echo     matchLabels: >> mysql-deployment-minimal.yaml
echo       app: mysql >> mysql-deployment-minimal.yaml
echo   strategy: >> mysql-deployment-minimal.yaml
echo     type: Recreate >> mysql-deployment-minimal.yaml
echo   template: >> mysql-deployment-minimal.yaml
echo     metadata: >> mysql-deployment-minimal.yaml
echo       labels: >> mysql-deployment-minimal.yaml
echo         app: mysql >> mysql-deployment-minimal.yaml
echo     spec: >> mysql-deployment-minimal.yaml
echo       containers: >> mysql-deployment-minimal.yaml
echo       - image: mysql:8.0 >> mysql-deployment-minimal.yaml
echo         name: mysql >> mysql-deployment-minimal.yaml
echo         env: >> mysql-deployment-minimal.yaml
echo         - name: MYSQL_ROOT_PASSWORD >> mysql-deployment-minimal.yaml
echo           valueFrom: >> mysql-deployment-minimal.yaml
echo             secretKeyRef: >> mysql-deployment-minimal.yaml
echo               name: mysql-secret >> mysql-deployment-minimal.yaml
echo               key: password >> mysql-deployment-minimal.yaml
echo         - name: MYSQL_DATABASE >> mysql-deployment-minimal.yaml
echo           value: "testdb" >> mysql-deployment-minimal.yaml
echo         ports: >> mysql-deployment-minimal.yaml
echo         - containerPort: 3306 >> mysql-deployment-minimal.yaml
echo           name: mysql >> mysql-deployment-minimal.yaml
echo         volumeMounts: >> mysql-deployment-minimal.yaml
echo         - name: mysql-persistent-storage >> mysql-deployment-minimal.yaml
echo           mountPath: /var/lib/mysql >> mysql-deployment-minimal.yaml
echo         resources: >> mysql-deployment-minimal.yaml
echo           requests: >> mysql-deployment-minimal.yaml
echo             memory: "128Mi" >> mysql-deployment-minimal.yaml
echo             cpu: "100m" >> mysql-deployment-minimal.yaml
echo           limits: >> mysql-deployment-minimal.yaml
echo             memory: "256Mi" >> mysql-deployment-minimal.yaml
echo             cpu: "200m" >> mysql-deployment-minimal.yaml
echo       volumes: >> mysql-deployment-minimal.yaml
echo       - name: mysql-persistent-storage >> mysql-deployment-minimal.yaml
echo         persistentVolumeClaim: >> mysql-deployment-minimal.yaml
echo           claimName: mysql-pv-claim >> mysql-deployment-minimal.yaml

echo.
echo "Applying the deployment..."
oc apply -f mysql-deployment-minimal.yaml

echo.
echo 5. Waiting for pod to be ready...
echo "This may take a few minutes on free trial..."
oc wait --for=condition=ready pod -l app=mysql --timeout=600s

echo.
echo 6. Checking final status...
oc get pods -l app=mysql
oc get pvc mysql-pv-claim

echo.
echo 7. If still pending, checking resource quotas and limits...
oc get resourcequota --all-namespaces
oc get limitrange --all-namespaces

echo.
echo 8. Cleaning up temporary files...
del mysql-pvc-minimal.yaml
del mysql-deployment-minimal.yaml

echo.
echo ========================================
echo Fix Complete
echo ========================================
pause
