#!/bin/bash

set -Eeuo pipefail

readonly PREFIX="akst-gpk3s0"

readonly RG_NAME="${PREFIX}-rg"
readonly RG_LOCATION="eastus"

readonly AKS_NAME="${PREFIX}-aks"
readonly FRONTEND_POOL_NAME="frontendPool"
readonly BACKEND_POOL_NAME="backendPool"

readonly VNET_NAME="${PREFIX}-vnet"
readonly AKS_SUBNET_NAME="${AKS_NAME}-subnet"

echo "--- Creating resource group"
echo "    name: ${RG_NAME}"
echo "    location: ${RG_LOCATION}"
az group create --name $RG_NAME --location $RG_LOCATION

echo "--- Creating virtual network"
echo "    name: ${VNET_NAME}"
echo "    subnet: ${AKS_SUBNET_NAME}"
az network vnet create \
    --resource-group $RG_NAME \
    --name $VNET_NAME \
    --address-prefixes 10.1.0.0/16 \
    --subnet-name $AKS_SUBNET_NAME \
    --subnet-prefix 10.1.1.0/24

readonly AKS_SUBNET_ID=$(az network vnet subnet show \
	--resource-group $RG_NAME \
	--vnet-name $VNET_NAME \
	--name $AKS_SUBNET_NAME \
	--query id -o tsv)

echo "--- Creating AKS"
echo "    name: ${AKS_NAME}"
az aks create \
	--resource-group $RG_NAME \
	--name $AKS_NAME \
	--network-plugin "kubenet" \
	--node-pool-name "system" \
	--node-count 1 \
	--node-vm-size "Standard_B2s_v2" \
	--vnet-subnet-id $AKS_SUBNET_ID \
	--load-balancer-sku "standard" \
	--service-cidr 10.2.0.0/24 \
	--dns-service-ip 10.2.0.10 \
	--node-pool-taints "CriticalAddonsOnly=true:NoSchedule"

echo "--- Creating ${FRONTEND_POOL_NAME}"
az aks nodepool add \
	--resource-group $RG_NAME \
	--cluster-name $AKS_NAME \
	--name $FRONTEND_POOL_NAME \
	--mode "User" \
	--node-count 1 \
	--node-vm-size "Standard_B2s_v2" \
	--labels "app=frontend"

echo "--- Creating ${BACKEND_POOL_NAME}"
az aks nodepool add \
	--resource-group $RG_NAME \
	--cluster-name $AKS_NAME \
	--name $BACKEND_POOL_NAME \
	--mode "User" \
	--node-count 1 \
	--node-vm-size "Standard_B2s_v2" \
	--labels "app=backend"
