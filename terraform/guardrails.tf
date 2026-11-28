# Guardrail del namespace inference: confini di piattaforma, non configurazione dell'app.
# L'app (ArgoCD) può aggiungere NetworkPolicy di allow, non può togliere questi.

# Default-deny: blocca tutto il traffico in ingresso e in uscita per ogni pod del namespace.
resource "kubernetes_network_policy_v1" "inference_default_deny" {
  metadata {
    name      = "default-deny-all"
    namespace = kubernetes_namespace_v1.inference.metadata[0].name
  }
  spec {
    pod_selector {}                      # selettore vuoto = tutti i pod del namespace
    policy_types = ["Ingress", "Egress"] # nessuna regola ingress/egress = niente permesso
  }
}

# Tetto di risorse dell'intero namespace: protegge il nodo da errori nei manifest dell'app.
resource "kubernetes_resource_quota_v1" "inference" {
  metadata {
    name      = "inference-quota"
    namespace = kubernetes_namespace_v1.inference.metadata[0].name
  }
  spec {
    hard = {
      "requests.memory" = "3Gi"
      "limits.memory"   = "4Gi" # modello (~3Gi) + spazio per un pod di test o un rollout
      "pods"            = "4"
    }
  }
}

# Valori predefiniti per i container che non dichiarano risorse.
# Senza questo, con la quota su limits/requests, quei pod verrebbero rifiutati.
resource "kubernetes_limit_range_v1" "inference" {
  metadata {
    name      = "inference-defaults"
    namespace = kubernetes_namespace_v1.inference.metadata[0].name
  }
  spec {
    limit {
      type = "Container"
      default = { # limit applicato se il container non lo dichiara
        memory = "256Mi"
      }
      default_request = { # request applicata se il container non la dichiara
        cpu    = "50m"
        memory = "128Mi"
      }
      max = { # nessun singolo container oltre questo
        memory = "3Gi"
      }
    }
  }
}
