defmodule KnapsackWithTree do
  def solve_01(items, capacity) do
    # Start with node_id 0 and build complete tree
    {max_value, chosen_items, solutions_tree} =
      build_complete_tree(items, capacity, 0, [], %{node_id: 0, type: :root})

    # Mark optimal path after tree is fully built
    tree_with_optimal = mark_optimal_path(solutions_tree, max_value)

    {max_value, chosen_items, tree_with_optimal}
  end

  defp build_complete_tree([], remaining_capacity, current_value, chosen_items, tree_node) do
    # FIXED: Use Map.merge instead of update syntax
    leaf_node =
      Map.merge(tree_node, %{
        type: :solution,
        remaining_capacity: remaining_capacity,
        value: current_value,
        items: Enum.reverse(chosen_items),
        is_optimal: false
      })

    {current_value, chosen_items, leaf_node}
  end

  defp build_complete_tree(
         [current_item | rest_items],
         remaining_capacity,
         current_value,
         chosen_items,
         tree_node
       ) do
    {name, weight, value} = current_item

    # FIXED: Use Map.merge for decision node
    decision_node =
      Map.merge(tree_node, %{
        type: :decision,
        item: name,
        item_details: {weight, value},
        remaining_capacity: remaining_capacity,
        current_value: current_value,
        current_items: Enum.reverse(chosen_items),
        decisions: [],
        best_value: 0,
        best_items: []
      })

    # Build SKIP branch completely
    {value_skip, items_skip, skip_tree} =
      build_complete_tree(rest_items, remaining_capacity, current_value, chosen_items, %{
        node_id: tree_node.node_id + 1,
        type: :skip_branch
      })

    skip_decision = %{
      type: :skip,
      item: name,
      result_value: value_skip,
      result_items: items_skip,
      subtree: skip_tree,
      optimal?: false
    }

    # Build TAKE branch completely (if possible)
    take_decision =
      if weight <= remaining_capacity do
        {value_take, items_take, take_tree} =
          build_complete_tree(
            rest_items,
            remaining_capacity - weight,
            current_value + value,
            [name | chosen_items],
            %{
              node_id: get_next_node_id(skip_tree),
              type: :take_branch
            }
          )

        %{
          type: :take,
          item: name,
          result_value: value_take,
          result_items: items_take,
          subtree: take_tree,
          optimal?: false
        }
      else
        %{
          type: :take,
          item: name,
          result_value: -1,
          result_items: [],
          subtree: %{type: :invalid, reason: "Item too heavy: #{name}"},
          optimal?: false
        }
      end

    # Determine which branch gives better value
    valid_take_value =
      if take_decision.result_value != -1, do: take_decision.result_value, else: -1

    skip_value = value_skip

    {best_value, best_items, optimal_path} =
      if valid_take_value > skip_value do
        {valid_take_value, take_decision.result_items, :take}
      else
        {skip_value, items_skip, :skip}
      end

    # Mark the optimal decision
    decisions =
      [skip_decision, take_decision]
      |> Enum.map(fn decision ->
        if decision.type == optimal_path do
          %{decision | optimal?: true}
        else
          %{decision | optimal?: false}
        end
      end)

    final_node =
      Map.merge(decision_node, %{
        decisions: decisions,
        optimal_path: optimal_path,
        best_value: best_value,
        best_items: best_items
      })

    {best_value, best_items, final_node}
  end

  defp get_next_node_id(%{node_id: node_id}), do: node_id + 1
  defp get_next_node_id(_), do: 1

  # FIXED: Updated print_solutions_tree to handle missing optimal_path
  def print_solutions_tree(tree, indent \\ 0) do
    spaces = String.duplicate("  ", indent)

    case tree do
      %{type: :solution, value: value, items: items, is_optimal: optimal} ->
        optimal_indicator = if optimal, do: "⭐ OPTIMAL ", else: ""
        remaining_cap = tree.remaining_capacity || "unknown"

        IO.puts(
          "#{spaces}#{optimal_indicator}Leaf: value=#{value}, items=#{inspect(items)}, capacity=#{remaining_cap}"
        )

      %{type: :decision, item: item, item_details: {weight, item_value}} = node ->
        current_val = node.current_value || 0
        cap = node.remaining_capacity || "unknown"
        optimal_path = node.optimal_path || "not calculated"

        IO.puts("#{spaces}┌─ Decision: #{item} (weight=#{weight}, value=#{item_value})")
        IO.puts("#{spaces}│  Current: value=#{current_val}, capacity=#{cap}")
        IO.puts("#{spaces}│  Optimal choice: #{optimal_path}")

        Enum.each(node.decisions || [], fn decision ->
          arrow = if decision.optimal?, do: "▶ ", else: "  "
          IO.puts("#{spaces}├──#{arrow}#{String.upcase(Atom.to_string(decision.type))} branch:")
          print_solutions_tree(decision.subtree, indent + 4)
        end)

        IO.puts("#{spaces}└─ End decision for #{item}")

      %{type: :invalid, reason: reason} ->
        IO.puts("#{spaces}❌ #{reason}")

      %{type: :root} = node ->
        IO.puts("#{spaces}🌳 ROOT NODE")
        # Remove the :type and print the rest
        print_solutions_tree(Map.delete(node, :type), indent)

      other ->
        IO.puts("#{spaces}Unknown node type: #{inspect(Map.take(other, [:type, :node_id]))}")
    end
  end

  def mark_optimal_path(tree, optimal_value) do
    case tree do
      %{type: :solution, value: value} = node ->
        %{node | is_optimal: value == optimal_value}

      %{type: :decision, decisions: decisions} = node ->
        updated_decisions =
          Enum.map(decisions, fn decision ->
            %{decision | subtree: mark_optimal_path(decision.subtree, optimal_value)}
          end)

        %{node | decisions: updated_decisions}

      other ->
        other
    end
  end

  def items do
    [
      {"gold", 5, 5000},
      {"statue", 10, 8000},
      {"gem", 2, 2000},
      {"vase", 7, 6000}
    ]
  end
end

# Test with smaller capacity first
IO.puts("=== Testing Knapsack with Solutions Tree ===")
{max_value, chosen_items, tree} = KnapsackWithTree.solve_01(KnapsackWithTree.items(), 15)

IO.puts("\n=== OPTIMAL SOLUTION ===")
IO.puts("Max value: #{max_value}")
IO.puts("Items: #{inspect(chosen_items)}")

IO.puts("\n=== SOLUTIONS TREE ===")
KnapsackWithTree.print_solutions_tree(tree)
