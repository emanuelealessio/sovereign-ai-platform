# Identità usata dai pod agent per deployare le app in "platform"
resource "kubernetes_service_account_v1" "deployer" {
  metadata {
    name      = "deployer"
    namespace = kubernetes_namespace.ci_agents.metadata[0].name
  }
}

# Permessi minimi per applicare i manifest dell'app e attendere il rollout
resource "kubernetes_role_v1" "app_deployer" {
  metadata {
    name      = "app-deployer"
    namespace = kubernetes_namespace.platform.metadata[0].name
  }

  rule {
    api_groups = ["apps"]
    resources  = ["deployments"]
    verbs      = ["get", "list", "watch", "create", "patch"]
  }

  rule {
    api_groups = ["apps"]
    resources  = ["replicasets"]
    verbs      = ["get", "list", "watch"]
  }

  rule {
    api_groups = [""]
    resources  = ["services"]
    verbs      = ["get", "create", "patch"]
  }

  rule {
    api_groups = [""]
    resources  = ["pods"]
    verbs      = ["get", "list", "watch"]
  }
}

# Lega l'identità "deployer" (in ci-agents) ai permessi in "platform"
resource "kubernetes_role_binding_v1" "deployer_app_deployer" {
  metadata {
    name      = "deployer-app-deployer"
    namespace = kubernetes_namespace.platform.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.app_deployer.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.deployer.metadata[0].name
    namespace = kubernetes_namespace.ci_agents.metadata[0].name
  }
}



# Identità del controller Jenkins
resource "kubernetes_service_account_v1" "jenkins" {
  metadata {
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
}

# Permessi per lanciare e gestire i pod agent
resource "kubernetes_role_v1" "agent_manager" {
  metadata {
    name      = "agent-manager"
    namespace = kubernetes_namespace.ci_agents.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["pods"]
    verbs      = ["create", "get", "list", "watch", "delete"]
  }
  rule {
    api_groups = [""]
    resources  = ["pods/log"]
    verbs      = ["get"]
  }
  rule {
    api_groups = [""]
    resources  = ["pods/exec"]
    verbs      = ["create"]
  }

  # ... una regola per pods/log, una per pods/exec
}

# Lega il controller ai permessi in ci-agents
resource "kubernetes_role_binding_v1" "jenkins_agent_manager" {
  metadata {
    name      = "jenkins-agent-manager"
    namespace = kubernetes_namespace.ci_agents.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.agent_manager.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.jenkins.metadata[0].name
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
}
# Permessi del controller nel proprio namespace:
# il sidecar config-reload legge le ConfigMap JCasC per ricaricare la configurazione
resource "kubernetes_role_v1" "casc_reader" {
  metadata {
    name      = "casc-reader"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["configmaps"]
    verbs      = ["get", "list", "watch"]
  }
}

# Lega il controller ai permessi di lettura della configurazione in "jenkins"
resource "kubernetes_role_binding_v1" "jenkins_casc_reader" {
  metadata {
    name      = "jenkins-casc-reader"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role_v1.casc_reader.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = kubernetes_service_account_v1.jenkins.metadata[0].name
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
}
