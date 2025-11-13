# Coding standards

**Purpose:** Reduce cognitive load and maintain code that future developers (including yourself) can understand quickly.

**Philosophy:** We optimize for reading and understanding, not for writing. Code is read far more often than it's written.

---

## Core principle: Minimize cognitive load

> Cognitive load is how much a developer needs to think to complete a task.

The average person can hold roughly **4 chunks** in working memory. Once cognitive load exceeds this threshold, understanding becomes exponentially harder.

**Our goal:** Reduce any cognitive load beyond what is intrinsic to the problem we're solving.

---

## 1. Write obvious code

### ✅ Do: Use clear, explicit names
```python
def calculate_user_subscription_renewal_date(user_id, subscription_type):
    # Clear what this does
    pass
```

### ❌ Don't: Use clever abbreviations
```python
def calc_usr_sub_ren(uid, st):
    # What does this mean?
    pass
```

**Why:** Every unclear name adds cognitive load. Developers must pause, figure out the meaning, and hold it in memory.

---

## 2. Avoid deeply nested logic

### ❌ Don't: Nest conditions deeply
```python
if user:
    if user.is_active:
        if user.has_subscription:
            if subscription.is_valid():
                # Do something
```
**Cognitive load:** 🤯 You must hold 4 conditions in your head simultaneously.

### ✅ Do: Use early returns (guard clauses)
```python
if not user:
    return error("User not found")
if not user.is_active:
    return error("User inactive")
if not user.has_subscription:
    return error("No subscription")
if not subscription.is_valid():
    return error("Invalid subscription")

# Now do the actual work
```
**Cognitive load:** 🧠 Each condition is independent. Linear, easy to follow.

---

## 3. Limit function arguments

### ❌ Don't: Pass many individual arguments
```python
def create_user(name, email, age, address, city, country, postal_code, phone):
    pass
```
**Cognitive load:** 🤯 8 parameters to remember and order correctly.

### ✅ Do: Group related data
```python
def create_user(user_profile: UserProfile, contact_info: ContactInfo):
    pass
```
**Cognitive load:** 🧠 Only 2 meaningful chunks to remember.

**Rule of thumb:** If you have more than 3-4 parameters, consider grouping them.

---

## 4. Keep functions focused (single responsibility)

### ❌ Don't: Mix unrelated concerns
```python
def process_order(order):
    # Validate payment
    # Update inventory
    # Send email
    # Log analytics
    # Update customer points
    # Generate invoice
```
**Cognitive load:** 🤯 Must understand 6 different domains simultaneously.

### ✅ Do: One function, one job
```python
def process_order(order):
    validate_payment(order)
    update_inventory(order)
    send_confirmation_email(order)
    
    # Clear sequence of high-level steps
```

---

## 5. Avoid "smart" code

### ❌ Don't: Write clever one-liners
```python
result = [x for x in items if x.status == 'active' and x.created > cutoff_date and x.owner in valid_owners and not x.archived]
```
**Cognitive load:** 🤯 Must parse and understand 4 conditions in one dense line.

### ✅ Do: Write boring, obvious code
```python
active_items = [x for x in items if x.status == 'active']
recent_items = [x for x in active_items if x.created > cutoff_date]
authorized_items = [x for x in recent_items if x.owner in valid_owners]
result = [x for x in authorized_items if not x.archived]
```
**Cognitive load:** 🧠 Each step is trivial to understand.

**Remember:** If you write the code as cleverly as possible, you are, by definition, not smart enough to debug it. _(Brian Kernighan)_

---

## 6. Avoid unnecessary abstractions

### ❌ Don't: Create abstractions prematurely
```python
class AbstractUserFactoryBuilder:
    def create_builder(self):
        return UserFactory()

class UserFactory:
    def create_user(self):
        return User()
```
**Cognitive load:** 🤯 Must understand an architecture that adds no value.

### ✅ Do: Start simple, add abstractions when needed
```python
def create_user(name, email):
    return User(name=name, email=email)
```
**Cognitive load:** 🧠 Obvious what this does.

**When to abstract:** When you have 3+ concrete examples showing a pattern. Not before.

---

## 7. Reduce intermediate variables for simple operations

### ❌ Don't: Create variables that don't add clarity
```python
user = get_user(user_id)
email = user.email
lowercase_email = email.lower()
return lowercase_email
```
**Cognitive load:** 🧠++ Must track 4 variables for a trivial operation.

### ✅ Do: Chain simple operations
```python
return get_user(user_id).email.lower()
```
**Cognitive load:** 🧠 One clear intent: get the lowercase email.

**But:** If operations are complex, break them down for clarity.

---

## 8. Name booleans positively

### ❌ Don't: Use negative boolean names
```python
if not is_not_valid:
    # Wait, what?
```
**Cognitive load:** 🤯 Double negatives require mental gymnastics.

### ✅ Do: Use positive names
```python
if is_valid:
    # Clear
```

---

## 9. Avoid long parameter lists with booleans

### ❌ Don't: Use boolean flags to change behavior
```python
send_email(user, subject, body, True, False, True, False)
# What do these booleans mean?
```
**Cognitive load:** 🤯 Must look up function signature every time.

### ✅ Do: Use explicit method names or parameters
```python
send_email(
    user=user,
    subject=subject,
    body=body,
    include_attachment=True,
    send_immediately=False
)
```

Or better:
```python
send_email_with_attachment(user, subject, body)
```

---

## 10. Comments explain "why", not "what"

### ❌ Don't: State the obvious
```python
# Increment the counter
counter += 1
```

### ✅ Do: Explain non-obvious decisions
```python
# We retry 3 times because the payment gateway times out intermittently
# under load. Ticket: DI-12345
max_retries = 3
```

---

## 11. Keep modules deep, not shallow

**Deep module:** Simple interface hiding complex implementation.

**Shallow module:** Complex interface for simple implementation.

### ✅ Example: Unix file I/O (deep module)
```python
# Only 5 functions for all file operations
open(), read(), write(), lseek(), close()
```
**Cognitive load:** 🧠 Learn 5 functions, do everything with files.

### ❌ Example: Shallow modules
```python
# 20 different methods for reading a file
read_file(), read_file_async(), read_file_with_encoding(), 
read_file_line_by_line(), read_file_in_chunks(), ...
```
**Cognitive load:** 🤯 Which one do I use? What's the difference?

**Aim for:** Powerful functionality behind simple interfaces.

---

## 12. Make errors obvious

### ❌ Don't: Silently fail or return cryptic codes
```python
def get_user(user_id):
    # Returns None on error, but why?
    return None
```

### ✅ Do: Fail loudly with clear messages
```python
def get_user(user_id):
    if not user_exists(user_id):
        raise UserNotFoundError(f"User {user_id} does not exist")
    return fetch_user(user_id)
```

---

## 13. Consistency trumps personal preference

**Pick one style and stick to it across the codebase.**

### ❌ Don't: Mix styles
```python
getUserEmail()  # camelCase
get_user_name()  # snake_case
GetUserID()     # PascalCase
```

### ✅ Do: Be consistent
```python
get_user_email()
get_user_name()
get_user_id()
```

---

## 14. Avoid hidden side effects

### ❌ Don't: Hide state changes in innocent-looking functions
```python
def calculate_total(items):
    # Surprise! This also updates the database
    db.update_last_calculation_time()
    return sum(item.price for item in items)
```
**Cognitive load:** 🤯 Must read implementation to know it modifies state.

### ✅ Do: Make side effects explicit
```python
def calculate_and_record_total(items):
    total = sum(item.price for item in items)
    db.update_last_calculation_time()
    return total
```

Or better, separate concerns:
```python
def calculate_total(items):
    return sum(item.price for item in items)

def record_calculation():
    db.update_last_calculation_time()
```

---

## 15. Avoid magic numbers and strings

### ❌ Don't: Use unexplained literals
```python
if status == 3:
    # What does 3 mean?
```

### ✅ Do: Use named constants
```python
STATUS_APPROVED = 3

if status == STATUS_APPROVED:
    # Clear
```

---

## Code review checklist

When reviewing code (yours or others'), ask:

1. **Can I understand this in under 30 seconds?** If not, cognitive load is too high.
2. **Do I need to jump around to understand what's happening?** If yes, consider consolidating.
3. **Are there variables/functions/classes with unclear names?** Rename them.
4. **Is there clever code that makes me feel dumb?** Simplify it.
5. **Would a junior developer understand this?** If not, it's too complex.
6. **Am I adding abstractions because I might need them someday?** YAGNI (You Aren't Gonna Need It).

---

## Remember

> Debugging is twice as hard as writing the code in the first place. Therefore, if you write the code as cleverly as possible, you are, by definition, not smart enough to debug it.
> 
> _Brian Kernighan_

**Write code for the next developer.** That developer might be you in 6 months, and you will have forgotten everything.

---

## Language-specific conventions

### Python
- Follow PEP 8
- Max line length: 120 characters
- Use single quotes for strings
- Use `list`, `dict`, `tuple` instead of `List`, `Dict`, `Tuple`
- Write docstrings in Google format (third person for actions: "Sets up the client.")
- Sort imports: stdlib, external, internal (with empty lines between)
- Use pathlib for paths
- No spaces or tabs on empty lines

### Other languages
- Follow established community conventions (ESLint for JS, RuboCop for Ruby, etc.)
- Consistency within the codebase is more important than personal preference
# Design patterns

**Purpose:** Guide architectural decisions that minimize cognitive load and maximize maintainability.

**Philosophy:** Simpler is better. Avoid architectural complexity unless it solves a real, current problem.

---

## Core principle: Fight complexity

> Software systems are perhaps the most intricate and complex things humanity makes. The fewer components there are in the system, the fewer issues there will be.
> 
> _Fred Brooks, The Mythical Man-Month_

**Our goal:** Keep the system as simple as possible while meeting actual requirements. Not theoretical future requirements.

---

## 1. Deep modules over shallow modules

**Deep module:** Simple interface, powerful functionality.  
**Shallow module:** Complex interface, simple functionality.

### ✅ Do: Create deep modules (Unix I/O example)
```python
# Simple interface to powerful file operations
file = open(path)
data = file.read()
file.write(data)
file.close()
```
**Cognitive load:** 🧠 Learn 5 functions, handle all file operations.

### ❌ Don't: Create shallow modules
```python
# Complex interface for basic operations
reader = FileReaderFactory().create_reader(FileType.TEXT)
async_reader = AsyncFileReaderFactory().create_async_reader()
buffered_reader = BufferedFileReaderBuilder().with_buffer_size(1024).build()
```
**Cognitive load:** 🤯 Which one do I use? What's the difference?

**Rule:** If your interface is as complex as the implementation, you've created a shallow module.

---

## 2. Start with the simplest solution

### The YAGNI principle (You Aren't Gonna Need It)

**Don't build for hypothetical future requirements.**

### ❌ Don't: Build elaborate frameworks prematurely
```python
# "We might need multiple user types someday..."
class AbstractUserFactory:
    def create_user(self):
        raise NotImplementedError

class AdminUserFactory(AbstractUserFactory):
    def create_user(self):
        return AdminUser()

class RegularUserFactory(AbstractUserFactory):
    def create_user(self):
        return RegularUser()

class UserFactoryProvider:
    def get_factory(self, user_type):
        # ...mapping logic
```
**Cognitive load:** 🤯 For creating a single user type that exists today.

### ✅ Do: Start simple, evolve when needed
```python
# Start with what you actually need
def create_user(name, email):
    return User(name=name, email=email)

# When you actually have 3+ user types, then refactor
```
**Cognitive load:** 🧠 Obvious, maintainable.

**Rule:** Wait for **3 concrete examples** before abstracting. Not 1, not 2, not "maybe someday."

---

## 3. Avoid premature optimization

### ❌ Don't: Optimize for theoretical performance
```python
# Complex caching system before you know if you need it
class TripleLayerCacheManager:
    def __init__(self):
        self.l1_cache = LRUCache(size=100)
        self.l2_cache = RedisCache()
        self.l3_cache = DatabaseCache()
    
    def get(self, key):
        # Complex cache invalidation logic
        # Fallback chains
        # Cache warming strategies
```

### ✅ Do: Measure first, optimize later
```python
# Start simple
def get_user(user_id):
    return database.query("SELECT * FROM users WHERE id = ?", user_id)

# Add caching when metrics show it's needed
```

**Optimization checklist:**
1. Does profiling show this is actually slow?
2. Have we tried the simplest optimization first?
3. Will this complexity pay for itself in 6 months?

---

## 4. Prefer composition over inheritance

### ❌ Don't: Build deep inheritance hierarchies
```python
class Animal:
    pass

class Mammal(Animal):
    pass

class Carnivore(Mammal):
    pass

class Feline(Carnivore):
    pass

class Cat(Feline):
    pass
```
**Cognitive load:** 🤯 Must understand 5 levels of hierarchy. Changes ripple unpredictably.

### ✅ Do: Use composition
```python
class Cat:
    def __init__(self):
        self.movement = WalkBehavior()
        self.diet = CarnivoreDiet()
        
    def move(self):
        self.movement.execute()
```
**Cognitive load:** 🧠 Clear, modular, easy to change.

**Rule:** Favor composition unless inheritance captures a genuine "is-a" relationship.

---

## 5. Colocate related code

**Things that change together should live together.**

### ❌ Don't: Separate by layer excessively
```
/controllers/user_controller.py
/services/user_service.py
/repositories/user_repository.py
/models/user_model.py
/validators/user_validator.py
/serializers/user_serializer.py
```
**Cognitive load:** 🤯 Jump across 6 files to understand user operations.

### ✅ Do: Organize by feature
```
/users/
    user.py              # Model and core logic
    user_api.py          # API endpoints
    user_db.py           # Database operations
    user_validation.py   # Validation rules
```
**Cognitive load:** 🧠 Everything about users in one place.

**Rule:** Optimize for **reading and understanding**, not for abstract organizational purity.

---

## 6. Don't overuse design patterns

**Design patterns are tools, not goals.**

### ❌ Don't: Apply patterns because they sound impressive
```python
# Unnecessary Strategy + Factory + Singleton pattern
class PaymentStrategyFactory(Singleton):
    def create_strategy(self, payment_type):
        if payment_type == "credit_card":
            return CreditCardPaymentStrategy()
        elif payment_type == "paypal":
            return PayPalPaymentStrategy()

payment_processor = PaymentContext(PaymentStrategyFactory().create_strategy("credit_card"))
payment_processor.execute()
```

### ✅ Do: Use simple conditional logic
```python
def process_payment(payment_type, amount):
    if payment_type == "credit_card":
        charge_credit_card(amount)
    elif payment_type == "paypal":
        charge_paypal(amount)
```

**When to use a pattern:** When the simplicity gain outweighs the abstraction cost.

---

## 7. Design sacrifices (simplicity through constraints)

**Sometimes the best design is saying "no" to features that add disproportionate complexity.**

### Example 1: Redis hash expiration
Redis didn't support hash item expiration for years because it would have:
- Complicated the data model
- Required changes across many subsystems
- Added performance overhead

**The design sacrifice:** Top-level keys expire, items inside don't. Simple rule, simple implementation.

### Example 2: Vector databases
Some vector databases sacrifice storing full-precision vectors. Instead, they:
- Normalize on insert
- Quantize to smaller formats
- Don't retain original floats

**The design sacrifice:** You can't retrieve the exact vector you put in. But the system is simpler and faster.

**Ask yourself:**
- Can I remove 5% of features to eliminate 50% of complexity?
- What if this feature just didn't exist? Would it really hurt?
- Am I building this because users need it, or because it's architecturally elegant?

---

## 8. Avoid microservices unless you have a reason

### ❌ Don't: Split into microservices prematurely
```
UserService → AuthService → EmailService → NotificationService → LoggingService
```
**Cognitive load:** 🤯 
- Network failures to handle
- Distributed debugging
- Service discovery
- Eventually consistency
- Multiple deployments

### ✅ Do: Start with a modular monolith
```python
# Well-organized modules in one codebase
/app
    /users
    /auth
    /email
    /notifications
```
**Cognitive load:** 🧠 
- Simple debugging
- Easy refactoring
- One deployment
- Direct function calls

**When to split:** When you have **organizational** reasons (separate teams) or **scaling** reasons (measured, not imagined).

---

## 9. Boring technology is good

**The best software systems that stood the test of time - Linux, Kubernetes, Chrome, Redis - are boring inside.**

### ✅ Choose boring, proven solutions
- PostgreSQL over the latest NoSQL hype
- REST over GraphQL (unless you need it)
- Simple queues over complex event streams
- Standard libraries over fancy frameworks

### Why boring wins
- Fewer surprises
- Better documentation
- More developers know it
- Proven at scale
- Easier to debug

**Ask yourself:** Will this fancy technology still seem like a good idea in 2 years when I'm debugging a production issue at 2am?

---

## 10. Make dependencies explicit

### ❌ Don't: Hide dependencies
```python
class UserService:
    def create_user(self, name):
        # Surprise! This also depends on EmailService and LogService
        user = User(name)
        EmailService().send_welcome_email(user)
        LogService().log_user_creation(user)
        return user
```
**Cognitive load:** 🤯 Must read implementation to discover hidden dependencies.

### ✅ Do: Inject dependencies explicitly
```python
class UserService:
    def __init__(self, email_service, log_service):
        self.email_service = email_service
        self.log_service = log_service
    
    def create_user(self, name):
        user = User(name)
        self.email_service.send_welcome_email(user)
        self.log_service.log_user_creation(user)
        return user
```
**Cognitive load:** 🧠 Dependencies clear from constructor.

---

## 11. Avoid event-driven architecture unless necessary

### ❌ Don't: Use events for simple workflows
```python
# Order created → Event → Inventory service listens → 
# Inventory updated → Event → Email service listens → 
# Email sent → Event → Analytics service listens...
```
**Cognitive load:** 🤯 
- Hard to trace execution
- Debugging requires log aggregation
- Hard to reason about ordering
- Hidden coupling through event contracts

### ✅ Do: Use direct calls for simple workflows
```python
def process_order(order):
    inventory.reserve_items(order)
    email.send_confirmation(order)
    analytics.track_purchase(order)
```
**Cognitive load:** 🧠 
- Clear sequence
- Easy to debug
- Easy to test
- Obvious dependencies

**When to use events:** When you need **temporal decoupling** (fire and forget) or **unknown consumers** (plugins).

---

## 12. The interface principle

**Your API/interface is your commitment to your users. Make it small, stable, and obvious.**

### ✅ Good interface design
```python
class Cache:
    def get(self, key): pass
    def set(self, key, value): pass
    def delete(self, key): pass
```
**3 methods. Obvious what they do. Hard to use wrong.**

### ❌ Poor interface design
```python
class Cache:
    def get(self, key): pass
    def get_or_default(self, key, default): pass
    def get_multi(self, keys): pass
    def set(self, key, value): pass
    def set_with_ttl(self, key, value, ttl): pass
    def set_multi(self, items): pass
    def set_if_not_exists(self, key, value): pass
    def delete(self, key): pass
    def delete_multi(self, keys): pass
    def delete_matching(self, pattern): pass
    def exists(self, key): pass
    def get_ttl(self, key): pass
```
**12+ methods. Cognitive overload. Easy to use wrong.**

**Rule:** Every method you add is a forever commitment. Start minimal.

---

## 13. Configuration vs. code

### ❌ Don't: Make everything configurable
```yaml
# config.yaml with 200 options
database:
  connection:
    pool:
      size: 10
      timeout: 5000
      max_overflow: 20
      connection_timeout: 30
      idle_timeout: 300
  retry:
    max_attempts: 3
    backoff: exponential
    base_delay: 100
# ... 190 more options
```
**Cognitive load:** 🤯 Which options matter? What are safe values?

### ✅ Do: Sensible defaults, minimal configuration
```yaml
# config.yaml
database:
  url: postgresql://localhost/mydb
  pool_size: 10  # Only if you need to change it
```
**Cognitive load:** 🧠 Obvious and simple.

**Rule:** Configuration is for **things that change between environments**, not for every parameter you can think of.

---

## 14. Error handling: Fail fast, fail loud

### ❌ Don't: Silently recover or return nulls
```python
def get_user(user_id):
    try:
        return db.query(user_id)
    except Exception:
        return None  # What went wrong?
```

### ✅ Do: Fail explicitly with context
```python
def get_user(user_id):
    try:
        return db.query(user_id)
    except DatabaseConnectionError as e:
        raise UserServiceError(f"Cannot fetch user {user_id}: database unavailable") from e
    except UserNotFound:
        raise  # This is expected, pass it up
```

**Rule:** Fail fast, with clear error messages that help debugging.

---

## 15. Review your architecture for cognitive load

**Questions to ask in architecture reviews:**

1. **Can a new developer understand the system in a day?**
   - If no: Too complex.

2. **Can you trace a request from start to finish without jumping through 10+ files/services?**
   - If no: Too distributed.

3. **Do you need a diagram to explain basic operations?**
   - If yes: Might be overengineered.

4. **How easy is it to reproduce and debug an issue?**
   - If hard: Cognitive load is too high.

5. **Are there unique mental models or architectures developers must learn?**
   - If yes: Question if they add value.

6. **Would removing a component/layer make things simpler without losing important functionality?**
   - If yes: Consider removing it.

**Involve junior developers in reviews.** They will identify mentally demanding areas that senior developers have gotten used to.

---

## 16. The boring test

**Before adding architectural complexity, ask:**

1. Do we have a **measured, current problem** this solves?
2. Have we tried simpler solutions first?
3. Will this complexity pay for itself in 6 months?
4. Can a junior developer maintain this?
5. Would I want to debug this at 2am?

**If any answer is "no," choose the boring solution.**

---

## Architecture patterns we recommend

### For most projects (start here)
- **Modular monolith** with clear boundaries
- **Layered architecture** (API → Service → Data) - but colocated by feature
- **Boring tech stack** (proven databases, standard frameworks)
- **Direct function calls** for workflows
- **Simple interfaces** (deep modules)

### When you've outgrown the above
- **Microservices** (when you have organizational/scaling reasons)
- **Event-driven** (when you need temporal decoupling)
- **CQRS** (when reads/writes have drastically different requirements)

---

## Architecture patterns we are skeptical of

### Use with extreme caution
- Clean Architecture / Hexagonal Architecture (often creates shallow modules)
- DDD (often leads to over-abstraction)
- Event Sourcing (unless you truly need audit trail)
- Microservices-first (start monolith, split later)
- GraphQL (unless clients genuinely need flexible queries)

**Why skepticism?** These patterns trade simplicity for theoretical benefits. They work **if** you have the specific problems they solve. Otherwise, they're pure cognitive load.

---

## Remember

**The best architecture:**
- Is boring
- Has few components
- Has simple interfaces
- Is easy to debug
- Can be explained in 10 minutes
- Doesn't require special mental models

**The worst architecture:**
- Is "clever"
- Has many layers of abstraction
- Requires understanding 6 design patterns to add a feature
- Makes debugging feel like archaeology
- Requires a PhD to onboard

---

## Further reading

- [_A Philosophy of Software Design_](https://web.stanford.edu/~ouster/cgi-bin/book.php) by John Ousterhout
- [Cognitive Load Developer's Handbook](https://github.com/zakirullin/cognitive-load)
- [_The Mythical Man-Month_](https://en.wikipedia.org/wiki/The_Mythical_Man-Month) by Fred Brooks

---

**Choose boring. Future you will thank you.**
