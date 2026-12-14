# frozen_string_literal: true

# helps building the json format that is used by the treeview plugin
class DocumentTreeview
  CATEGORIES = %i[category0 category1 category2 category3 category4 category5 category6 category7].freeze

  def initialize(user_class)
    @user_class = user_class
  end

  # access the database to identify all the (flat) stored categories and bring
  # them into a tree structure
  def categories_tree
    tree = {}
    category_keys = retrieve_documents.order(*CATEGORIES).pluck(*CATEGORIES)
    category_keys.each do |keys|
      next if keys.first.blank?

      tree = a_to_h(keys, tree)
    end
    tree
  end

  # transform the format of categories tree to a format used by the
  # js to display trees in the view
  def category_js_nodes(cat_tree = categories_tree)
    nodes = []
    cat_tree.keys.sort.each do |key|
      node = { text: key, selectable: false, nodes: [] }
      node[:nodes] = category_js_nodes(cat_tree[key]) unless cat_tree[key].empty?
      nodes << node
    end
    nodes
  end

  # add all documents / links to the document efficient to the js formatted category
  def document_js_nodes
    js_nodes = category_js_nodes
    retrieve_documents.each do |document|
      nodes = category_nodes_for(document, js_nodes)
      nodes << document_node(document)
      nodes.sort_by! { |node| "#{node[:nodes] ? '0folder' : '1doc'}#{node[:text]}" } # folders before documents
    end
    js_nodes
  end

  def retrieve_documents
    @user_class == Admin ? Document.all : Document.where(admin_only: false)
  end

  # helper method to transform category arrays to an array
  def a_to_h(arr, hash)
    return {} if arr.empty? || arr.first.blank?

    cur_key = arr.shift
    cur_hash = hash[cur_key]
    hash[cur_key] = cur_hash = {} if cur_hash.nil?
    a_to_h(arr, cur_hash)
    hash
  end

  private

  # the list of nodes the document belongs into: walks down the category path
  def category_nodes_for(document, js_nodes)
    nodes = js_nodes
    CATEGORIES.filter_map { |category| document[category] }.each do |category|
      folder = nodes.find { |node| node[:text] == category }
      nodes = folder[:nodes] if folder
    end
    nodes
  end

  def document_node(document)
    {
      text: document.title,
      href: Rails.application.routes.url_helpers.document_path(document),
      documentId: document.id,
      icon: 'book'
    }
  end
end
