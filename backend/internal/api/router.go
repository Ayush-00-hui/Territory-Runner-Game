package api

import (
	"net/http"

	"github.com/Ayush-00-hui/Territory-Runner-Game/backend/internal/auth"
	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
	"github.com/go-chi/cors"
)

// SetupRouter initializes the Chi router with middlewares, routes, and authentication.
func SetupRouter(api *API, authenticator *auth.Authenticator, allowedOrigins ...string) http.Handler {
	r := chi.NewRouter()

	// Standard production middlewares
	r.Use(middleware.RequestID)
	// Apply proxy-validated client IP only when trusted proxies are configured
	if api != nil && api.trustedProxies != nil {
		r.Use(func(next http.Handler) http.Handler {
			return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				r.RemoteAddr = GetClientIP(r, api.trustedProxies)
				next.ServeHTTP(w, r)
			})
		})
	}
	r.Use(middleware.Logger)
	r.Use(middleware.Recoverer)
	r.Use(api.MetricsMiddleware)

	origins := allowedOrigins
	if len(origins) == 0 {
		origins = []string{"*"}
	}

	allowCredentials := true
	for _, o := range origins {
		if o == "*" {
			// Per CORS specification, wildcard '*' cannot be used with AllowCredentials: true
			allowCredentials = false
			break
		}
	}

	// CORS configuration based on allowed origins
	r.Use(cors.Handler(cors.Options{
		AllowedOrigins:   origins,
		AllowedMethods:   []string{"GET", "POST", "PUT", "DELETE", "OPTIONS"},
		AllowedHeaders:   []string{"Accept", "Authorization", "Content-Type", "X-Dev-User", "Idempotency-Key", "X-Request-Id"},
		ExposedHeaders:   []string{"Link", "Retry-After", "X-Request-Id"},
		AllowCredentials: allowCredentials,
		MaxAge:           300,
	}))

	// Public Health, Readiness, Config, and Observability Endpoints
	r.Get("/healthz", api.HandleHealthz)
	r.Get("/readyz", api.HandleReadyz)
	r.Get("/metrics", api.HandleMetrics)
	r.Get("/v1/config", api.HandleGetConfig)

	// Real-Time WebSocket Route
	r.Get("/v1/ws", api.HandleWebSocket)

	// API v1 routes
	r.Route("/v1", func(v1 chi.Router) {
		v1.Use(authenticator.Middleware)

		v1.Get("/me", api.HandleGetMe)
		v1.Put("/me", api.HandleUpdateMe)
		v1.Delete("/me", api.HandleDeleteMe)
		v1.Get("/users/search", api.HandleSearchUsers)
		v1.Get("/me/settings", api.HandleGetSettings)
		v1.Put("/me/settings", api.HandleUpdateSettings)
		v1.Get("/me/privacy-zones", api.HandleGetPrivacyZones)
		v1.Put("/me/privacy-zones", api.HandleUpdatePrivacyZones)

		// Per-user and per-IP rate-limited runs submission
		if api.runsLimiter != nil {
			v1.With(RateLimitMiddleware(api.runsLimiter)).Post("/runs", api.HandleSubmitRun)
		} else {
			v1.Post("/runs", api.HandleSubmitRun)
		}

		v1.Get("/runs", api.HandleGetRuns)

		// Per-user and per-IP rate-limited coach generation
		if api.coachLimiter != nil {
			v1.With(RateLimitMiddleware(api.coachLimiter)).Post("/runs/{id}/coach", api.HandleRunCoach)
		} else {
			v1.Post("/runs/{id}/coach", api.HandleRunCoach)
		}

		v1.Get("/territories", api.HandleGetTerritories)
		v1.Get("/leaderboard", api.HandleGetLeaderboard)
		v1.Post("/device-token", api.HandleRegisterDeviceToken)
		v1.Get("/league/current", api.HandleGetCurrentLeague)
		v1.Get("/factions/standings", api.HandleGetFactionStandings)
		v1.Put("/me/faction", api.HandleUpdateUserFaction)

		// Social: Friends & Head-to-Head Duels
		v1.Get("/friends", api.HandleGetFriends)
		v1.Get("/friends/requests", api.HandleGetFriendRequests)
		v1.Post("/friends/request", api.HandleSendFriendRequest)
		v1.Put("/friends/request/{id}", api.HandleRespondFriendRequest)
		v1.Delete("/friends/{friendID}", api.HandleRemoveFriend)

		v1.Get("/duels", api.HandleGetDuels)
		v1.Post("/duels", api.HandleCreateDuel)
		v1.Put("/duels/{id}/accept", api.HandleAcceptDuel)
		v1.Put("/duels/{id}/decline", api.HandleDeclineDuel)

		// Social: Activity Feed, Kudos & Moderation
		v1.Get("/feed", api.HandleGetActivityFeed)
		v1.Post("/feed/{id}/kudos", api.HandleSetRunKudos)
		v1.Delete("/feed/{id}/kudos", api.HandleRemoveRunKudos)
		v1.Post("/feed/{id}/hide", api.HandleHidePost)
		v1.Post("/moderation/block", api.HandleBlockUser)
		v1.Delete("/moderation/block/{id}", api.HandleUnblockUser)
		v1.Post("/moderation/report", api.HandleReportContent)

		// Seasons & Crews
		v1.Get("/seasons/current", api.HandleGetCurrentSeason)
		v1.Get("/crews/my", api.HandleGetMyCrew)
		v1.Post("/crews", api.HandleCreateCrew)
		v1.Post("/crews/join", api.HandleJoinCrew)
		v1.Post("/crews/goals", api.HandleSetCrewGoal)
	})

	return r
}
